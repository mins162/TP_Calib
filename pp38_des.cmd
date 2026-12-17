

File {
  Grid      = "n32_fps.tdr"
  Parameter = "pp38_des.par"
  Plot      = "n38_des.tdr"
  Current   = "n38_des.plt"
  Output    = "n38_des.log"
}

Electrode {
  { Name="source"    Voltage=0.0 }
  { Name="drain"     Voltage=0.0 }
  { Name="gate"      Voltage=0.0 }
  { Name="substrate" Voltage=0.0 }
}

Physics { Fermi Temperature=303.15 }

Physics (Material=Silicon) {
  Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
  Recombination( SRH(DopingDependence) )
  EffectiveIntrinsicDensity( OldSlotboom )
}

Physics (MaterialInterface="Silicon/Oxide") {
  Charge( Conc=1e10 )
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

  Quasistationary( InitialStep=0.005 Increment=1.3 MinStep=1e-6 MaxStep=0.01
    Goal{ Name="gate"  Voltage=-6.0 }
    Goal{ Name="drain" Voltage=-6.0 } ){ Coupled{ Poisson Electron Hole } }
}


