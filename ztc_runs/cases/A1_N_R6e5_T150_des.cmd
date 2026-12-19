File {
  Grid      = "../../../n49_fps.tdr"
  Parameter = "../../cases/A1_N_R6e5_T150.par"
  Plot      = "A1_N_R6e5_T150_des.tdr"
  Current   = "A1_N_R6e5_T150_des.plt"
  Output    = "A1_N_R6e5_T150_des.log"
}

Electrode {
  { Name="source"    Voltage=0.0 Resist=600000 }
  { Name="drain"     Voltage=0.0 Resist=600000 }
  { Name="gate"      Voltage=0.0 }
  { Name="substrate" Voltage=0.0 }
}

Physics { Fermi Temperature=423.15 }

Physics (Material=Silicon) {
  Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
  Recombination( SRH(DopingDependence) )
  EffectiveIntrinsicDensity( OldSlotboom )
}

Physics (MaterialInterface="Silicon/Oxide") {
  Charge( Conc=8.9e11 )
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
  ErrRef(Electron)=1e13
  ErrRef(Hole)=1e13
}

Solve {
  Coupled( Iterations=100 LineSearchDamping=1e-8 ){ Poisson }
  Coupled{ Poisson Electron Hole }

  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=2.0 }
    Goal{ Name="drain" Voltage=2.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=3.0 }
    Goal{ Name="drain" Voltage=3.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=3.0 }
    Goal{ Name="drain" Voltage=1.5 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=3.0 }
    Goal{ Name="drain" Voltage=3.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=1.5 }
    Goal{ Name="drain" Voltage=3.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=4.0 }
    Goal{ Name="drain" Voltage=4.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=4.0 }
    Goal{ Name="drain" Voltage=2.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=4.0 }
    Goal{ Name="drain" Voltage=4.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=2.0 }
    Goal{ Name="drain" Voltage=4.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=5.0 }
    Goal{ Name="drain" Voltage=5.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=5.0 }
    Goal{ Name="drain" Voltage=2.5 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=5.0 }
    Goal{ Name="drain" Voltage=5.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=2.5 }
    Goal{ Name="drain" Voltage=5.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=6.0 }
    Goal{ Name="drain" Voltage=6.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=6.0 }
    Goal{ Name="drain" Voltage=3.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=6.0 }
    Goal{ Name="drain" Voltage=6.0 } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=3.0 }
    Goal{ Name="drain" Voltage=6.0 } ){ Coupled{ Poisson Electron Hole } }
}



