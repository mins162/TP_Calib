

Device NM {
  Electrode {
    { Name="source" Voltage=0.0 } { Name="drain" Voltage=0.0 }
    { Name="gate" Voltage=0.0 } { Name="substrate" Voltage=0.0 }
  }
  File { Grid="n49_fps.tdr" Parameter="pp153_des.par" }
  Physics { Fermi Temperature=383.15 AreaFactor=10 }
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
}

Device PM {
  Electrode {
    { Name="source" Voltage=0.0 } { Name="drain" Voltage=0.0 }
    { Name="gate" Voltage=0.0 } { Name="substrate" Voltage=0.0 }
  }
  File { Grid="n32_fps.tdr" Parameter="pp153_des.par" }
  Physics { Fermi Temperature=383.15 AreaFactor=20 }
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
}

File {
  Current = "n153_des.plt"
  Output  = "n153_des.log"
}

System {
  Vsource_pset vdd (dd 0) { dc = 0.0 }
  Vsource_pset vin (in 0) { pwl = (0 0 1e-9 0 2e-9 5.0 6e-6 5.0 6.001e-6 0 1.2e-5 0) }
  NM nm1 ( "drain"=out "gate"=in "source"=0  "substrate"=0 )
  PM pm1 ( "drain"=out "gate"=in "source"=dd "substrate"=dd )
  Capacitor_pset cl (out 0) { capacitance = 1.1e-12 }
  Plot "n153_sys" (time() v(in) v(out) v(dd))
}

Math {
  Extrapolate Derivatives RelErrControl Digits=5 RHSmin=1e-10
  Notdamped=100 Iterations=30
  NumberOfThreads=4
}

Solve {
  Coupled( Iterations=100 LineSearchDamping=1e-8 ){ Poisson }
  Coupled{ Poisson Electron Hole Contact Circuit }
  Quasistationary( InitialStep=0.02 Increment=1.5 MinStep=1e-6 MaxStep=0.1
    Goal{ Parameter=vdd.dc Value=5.0 } ){ Coupled{ Poisson Electron Hole Contact Circuit } }
  Transient( InitialTime=0 FinalTime=1.2e-5 InitialStep=1e-12 MinStep=1e-17
    MaxStep=6e-9 Increment=1.5 Decrement=2 ){ Coupled{ Poisson Electron Hole Contact Circuit } }
}



