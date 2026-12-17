#if @IdVg@ == 0
#noexec
#endif

#-- NMOS Specification
#if [string match "NMOS" @Domain@]
#define _CAR_    Electron

#define _IALM_   IALMob(AutoOrientation)
#define _DG_     eQuantumPotential
#define _QC_     eQuantumPotential(AutoOrientation density)

#define _Vdd_    @Vdd@
#define _VdLin_  7
#define _VdSat_  @Vdd@ 

#-- PMOS Specification
#elif [string match "PMOS" @Domain@]
#define _CAR_    Hole

#define _IALM_   IALMob(AutoOrientation PhononCombination=2)
#define _DG_     hQuantumPotential
#define _QC_     hQuantumPotential(AutoOrientation density)

#define _Vdd_    @<-1*Vdd>@
#define _VdLin_  -7
#define _VdSat_  @<-1*Vdd>@ 

#endif


File {
  Grid      = "n@node|sprocess@_fps.tdr"
  
  Parameter = "@parameter@"
  Plot      = "@tdrdat@"
  Current   = "@plot@"
  Output    = "@log@"
  
}

Electrode {
  { Name="source"    Voltage=0.0 }
  { Name="drain"     Voltage=0.0 }
  { Name="gate"      Voltage=0.0 }
  { Name="substrate" Voltage=0.0 }
}

Physics {Fermi}

Physics (Material=Silicon) {
  _QC_
  Mobility (
    Enormal (_IALM_) 
    HighFieldSaturation
  )
  Recombination(SRH)
  EffectiveIntrinsicDensity(OldSlotboom)
}

Plot{
  eDensity hDensity
  TotalCurrent/Vector eCurrent/Vector hCurrent/Vector
  eMobility hMobility
  eVelocity hVelocity
  eQuasiFermi hQuasiFermi
  eTemperature Temperature * hTemperature
  ElectricField/Vector Potential SpaceCharge
  Doping DonorConcentration AcceptorConcentration
  SRH Band2Band * Auger
  AvalancheGeneration eAvalancheGeneration hAvalancheGeneration
  eGradQuasiFermi/Vector hGradQuasiFermi/Vector
  eEparallel hEparallel eENormal hENormal
  BandGap 
  BandGapNarrowing
  Affinity
  ConductionBand ValenceBand
  eBarrierTunneling hBarrierTunneling * BarrierTunneling
  eTrappedCharge  hTrappedCharge
  eGapStatesRecombination hGapStatesRecombination
  eDirectTunnel hDirectTunnel
}

Math {
  Extrapolate
  Derivatives
  RelErrControl
  Digits=5
  RHSmin=1e-10
  Notdamped=100
  Iterations=50
  DirectCurrent
  ExitOnFailure
  
  # Uncomment if you have multiple CPUs
  #NumberOfThreads= 8
}

Solve {
  # 1. Initial solve for equilibrium
  Coupled ( Iterations=100 LineSearchDamping=1e-8 ){ Poisson _DG_ }
  Coupled { Poisson _CAR_ _DG_ }
  Save ( FilePrefix="n@node@_init" )

  # 2. Ramp gate voltage to desired bias (for example, to _Vdd_) 
  #    at zero drain voltage. This sets the transistor into a mode 
  #    where we can then sweep Vd.
  Quasistationary(
    InitialStep=1e-2 Increment=1.5 
    MinStep=1e-6 MaxStep=0.5
    Goal { Name="gate" Voltage=_VdLin_ }
  ){ Coupled { Poisson _CAR_ _DG_ } }
  Save ( FilePrefix="n@node@_VgLin" )

  # 3. Now sweep drain voltage from 0 to _VdMax_ at the fixed gate voltage.
  NewCurrentPrefix="IdVd_"
  Load ( FilePrefix = "n@node@_VgLin" )
  Quasistationary( 
    DoZero
    InitialStep=1e-2 Increment=1.2
    MinStep=1e-8 MaxStep=0.05
    Goal { Name="drain" Voltage=_Vdd_ } 
  ){ 
    Coupled { Poisson _CAR_ _DG_ }
    CurrentPlot( Time=(Range=(0 1) Intervals=18) )
    Plot ( Time = (0.0 ; 1) NoOverwrite)
    Plot(FilePrefix="n@node@_Off_Lin" Time=(0.00))
    Plot(FilePrefix="n@node@_On_Lin"  Time=(1))
  }

}