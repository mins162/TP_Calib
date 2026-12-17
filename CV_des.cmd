#if @CV@ == 0
#noexec
#endif

#if [string match "NMOS" @Domain@]
#define _QC_     eQuantumPotential(AutoOrientation density)
#define _IALM_   IALMob(AutoOrientation)

#elif [string match "PMOS" @Domain@]
#define _QC_     hQuantumPotential(AutoOrientation density)
#define _IALM_   IALMob(AutoOrientation PhononCombination=2)

#endif

Device CV {

Electrode {
            { name= "source" voltage= 0.0  }
            { name= "drain"  voltage= 0.0  }
            { name= "gate"   voltage= 0.0  }
            { name= "substrate"   voltage= 0.0  }
          }

File {
   * input files:
   Grid=    "@tdr@" 
   Parameter= "@parameter@"
   * output files:
   Plot=    "@tdrdat@"
   Current= "@plot@"
}

Physics{
   Fermi     
}

Physics (Material= Silicon) {
	_QC_
	Mobility (
	  Enormal (_IALM_) 
	  HighFieldSaturation
	)
      Recombination(SRH)
      EffectiveIntrinsicDensity(OldSlotboom)
      
}

}
* End of Device

File {
        ACExtract= "@acplot@"
        output=   "@log@" 
     }

Plot{
  eDensity hDensity
  TotalCurrent/Vector eCurrent/Vector hCurrent/Vector
  eMobility hMobility
  eVelocity hVelocity
  eQuasiFermi hQuasiFermi
  eTemperature hTemperature Temperature 
  ElectricField/Vector Potential SpaceCharge
  Doping DonorConcentration AcceptorConcentration
  SRH Band2Band 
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
  Digits= 5  
  Notdamped= 100
  Iterations= 25
  ExitOnFailure 
  RelTermMinDensity= 2e8
  DrForceRefDens= 1e12
  
  * Please uncomment if you have 8 CPUs or more
  **Number_of_Threads= 8
}

System {
         CV cv (gate=g drain=d source=s substrate=b)
         Vsource_pset  vg(g 0) { dc= 0}
         Vsource_pset  vd(d 0) { dc= 0}
         Vsource_pset  vs(s 0) { dc= 0}
         Vsource_pset  vb(b 0) { dc= 0}
       }

Solve {
#- Creating initial guess:
   Coupled(Iterations= 1000 LineSearchDamping= 1e-8){ Poisson eQuantumPotential hQuantumPotential } 
   Coupled{ Poisson eQuantumPotential hQuantumPotential Electron Hole } 

   Quasistationary( 
      InitialStep= 1e-2 Increment= 1.5 
      MinStep= 1e-5 MaxStep= 0.1 
      Goal { Parameter= vg.dc Voltage= @<-1.2*Vdd>@ } 
   ){ Coupled { Poisson eQuantumPotential hQuantumPotential Electron Hole } }

   NewCurrentPrefix="" 
   Quasistationary( 
      DoZero 
      InitialStep= 1e-2 Increment= 1.5 
      MinStep= 1e-5 MaxStep= 0.04
      Goal { Parameter= vg.dc Voltage=@<1.2*Vdd>@ } 
   ){ ACCoupled ( 
       StartFrequency= 1e6 EndFrequency= 1e6 NumberOfPoints= 1 Decade 
       Node(d s g b) Exclude(vd vs vg vb) 
       ACCompute (Time= (Range = (0 1)  Intervals= 50)) 
      ){ Poisson eQuantumPotential hQuantumPotential Electron Hole } 
   }
}

