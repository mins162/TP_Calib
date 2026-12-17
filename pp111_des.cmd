

File {
  Grid      = "n4_fps.tdr"
  Parameter = "pp111_des.par"
  Plot      = "n111_des.tdr"
  Current   = "n111_des.plt"
  Output    = "n111_des.log"
}

Electrode {
  { Name="source"    Voltage=0.0 }
  { Name="drain"     Voltage=0.0 }
  { Name="gate"      Voltage=0.0 }
  { Name="substrate" Voltage=0.0 }
}

Physics { Fermi Temperature=373.15 }

Physics (Material=Silicon) {
  Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
  Recombination( SRH(DopingDependence) )
  EffectiveIntrinsicDensity( OldSlotboom )
}

Physics (MaterialInterface="Silicon/Oxide") {
  Charge( Conc=1.21e12 )
  Traps(
    ( Acceptor Uniform fromMidBandGap EnergyMid=0.28  EnergySig=0.56 Conc=1.5e12 eXsection=1e-15 hXsection=1e-15 )
    ( Donor    Uniform fromMidBandGap EnergyMid=-0.28 EnergySig=0.56 Conc=1.5e12 eXsection=1e-15 hXsection=1e-15 )
  )
}

Plot {
  eDensity hDensity eMobility hMobility Potential SpaceCharge ElectricField/Vector
  Doping DonorConcentration AcceptorConcentration eTrappedCharge hTrappedCharge
}

Math {
  Extrapolate Derivatives RelErrControl Digits=5 RHSmin=1e-10
  Notdamped=100 Iterations=30 DirectCurrent ExitOnFailure
  NumberOfThreads=4
}

Solve {
  Coupled( Iterations=100 LineSearchDamping=1e-8 ){ Poisson }
  Coupled{ Poisson Electron Hole }

  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.5
    Goal{ Name="drain" Voltage=-0.1 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.2
    Goal{ Name="gate" Voltage=1.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.01 Increment=1.0 MinStep=1e-6 MaxStep=0.01
    Goal{ Name="gate" Voltage=-6.0 } ){ Coupled{ Poisson Electron Hole } }
}



