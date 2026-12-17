# TP_Calib sdevice deck
#  Mode = lin : Id-Vg, |Vd| = 0.1 V, Vg from +-1 V to -+6 V (0.07 V steps)
#  Mode = sat : Id_sat and Ieff bias points for VDD 3-6 V; satT0 = same with T-independent mobility (sdevice.par)
#  Qf [cm-2] fixed charge, Dit [cm-2 eV-1] uniform interface traps,
#  Temp [K], Mob = scale on hole Lombardi delta (surface roughness), see sdevice.par
#  Current is per um of width (2D); W is applied in post-processing.
#  Mode = inv3..inv6 (VDD 3-6 V) : mixed-mode inverter transient (see first branch)

#if [string match "inv*" @Mode@]
# ===== Mixed-mode CMOS inverter (RO stage): N W10/L20 (n49) + P W20/L20 (this branch)
#  load C = gate C of the next stage, Cox(18.7 nm) x (10x20 + 20x20 um2) = 1.1 pF
#  invN : VDD N V ; input: 0 -> VDD at 1 ns, back to 0 at THALF
#if [string match "inv3" @Mode@]
#define _VDD_ 3.0
#define _PWL_ (0 0  1e-9 0  2e-9 3.0  2e-5 3.0  2.0001e-5 0  4e-5 0)
#define _TEND_ 4e-5
#define _MAXS_ 2e-8
#elif [string match "inv4" @Mode@]
#define _VDD_ 4.0
#define _PWL_ (0 0  1e-9 0  2e-9 4.0  1e-5 4.0  1.0001e-5 0  2e-5 0)
#define _TEND_ 2e-5
#define _MAXS_ 1e-8
#elif [string match "inv5" @Mode@]
#define _VDD_ 5.0
#define _PWL_ (0 0  1e-9 0  2e-9 5.0  6e-6 5.0  6.001e-6 0  1.2e-5 0)
#define _TEND_ 1.2e-5
#define _MAXS_ 6e-9
#else
#define _VDD_ 6.0
#define _PWL_ (0 0  1e-9 0  2e-9 6.0  5e-6 6.0  5.001e-6 0  1e-5 0)
#define _TEND_ 1e-5
#define _MAXS_ 5e-9
#endif

Device NM {
  Electrode {
    { Name="source" Voltage=0.0 } { Name="drain" Voltage=0.0 }
    { Name="gate" Voltage=0.0 } { Name="substrate" Voltage=0.0 }
  }
  File { Grid="n49_fps.tdr" Parameter="@parameter@" }
  Physics { Fermi Temperature=@Temp@ AreaFactor=10 }
  Physics (Material=Silicon) {
    Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
    Recombination( SRH(DopingDependence) )
    EffectiveIntrinsicDensity( OldSlotboom )
  }
  Physics (MaterialInterface="Silicon/Oxide") {
    Charge( Conc=@Qf@ )
    Traps(
      ( Acceptor Uniform fromMidBandGap EnergyMid=0.28  EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
      ( Donor    Uniform fromMidBandGap EnergyMid=-0.28 EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
    )
  }
}

Device PM {
  Electrode {
    { Name="source" Voltage=0.0 } { Name="drain" Voltage=0.0 }
    { Name="gate" Voltage=0.0 } { Name="substrate" Voltage=0.0 }
  }
  File { Grid="n@node|sprocess@_fps.tdr" Parameter="@parameter@" }
  Physics { Fermi Temperature=@Temp@ AreaFactor=20 }
  Physics (Material=Silicon) {
    Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
    Recombination( SRH(DopingDependence) )
    EffectiveIntrinsicDensity( OldSlotboom )
  }
  Physics (MaterialInterface="Silicon/Oxide") {
    Charge( Conc=@Qf@ )
    Traps(
      ( Acceptor Uniform fromMidBandGap EnergyMid=0.28  EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
      ( Donor    Uniform fromMidBandGap EnergyMid=-0.28 EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
    )
  }
}

File {
  Current = "@plot@"
  Output  = "@log@"
}

System {
  Vsource_pset vdd (dd 0) { dc = 0.0 }
  Vsource_pset vin (in 0) { pwl = _PWL_ }
  NM nm1 ( "drain"=out "gate"=in "source"=0  "substrate"=0 )
  PM pm1 ( "drain"=out "gate"=in "source"=dd "substrate"=dd )
  Capacitor_pset cl (out 0) { capacitance = 1.1e-12 }
  Plot "n@node@_sys" (time() v(in) v(out) v(dd))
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
    Goal{ Parameter=vdd.dc Value=_VDD_ } ){ Coupled{ Poisson Electron Hole Contact Circuit } }
  Transient( InitialTime=0 FinalTime=_TEND_ InitialStep=1e-12 MinStep=1e-17
    MaxStep=_MAXS_ Increment=1.5 Decrement=2 ){ Coupled{ Poisson Electron Hole Contact Circuit } }
}

#else
#if [string match "PMOS" @Dev@]
#define _VDLIN_ -0.1
#define _VGSTART_ 1.0
#define _VEND_ -6.0
#define _V2_ -2.0
#define _V3_ -3.0
#define _V4_ -4.0
#define _V5_ -5.0
#define _H3_ -1.5
#define _H4_ -2.0
#define _H5_ -2.5
#define _H6_ -3.0
#else
#define _VDLIN_ 0.1
#define _VGSTART_ -1.0
#define _VEND_ 6.0
#define _V2_ 2.0
#define _V3_ 3.0
#define _V4_ 4.0
#define _V5_ 5.0
#define _H3_ 1.5
#define _H4_ 2.0
#define _H5_ 2.5
#define _H6_ 3.0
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

Physics { Fermi Temperature=@Temp@ }

Physics (Material=Silicon) {
  Mobility( DopingDependence Enormal(Lombardi) HighFieldSaturation )
  Recombination( SRH(DopingDependence) )
  EffectiveIntrinsicDensity( OldSlotboom )
}

Physics (MaterialInterface="Silicon/Oxide") {
  Charge( Conc=@Qf@ )
#if @Dit@ > 0
  Traps(
    ( Acceptor Uniform fromMidBandGap EnergyMid=0.28  EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
    ( Donor    Uniform fromMidBandGap EnergyMid=-0.28 EnergySig=0.56 Conc=@Dit@ eXsection=1e-15 hXsection=1e-15 )
  )
#endif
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

#if [string match "lin" @Mode@]
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.5
    Goal{ Name="drain" Voltage=_VDLIN_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.2
    Goal{ Name="gate" Voltage=_VGSTART_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.01 Increment=1.0 MinStep=1e-6 MaxStep=0.01
    Goal{ Name="gate" Voltage=_VEND_ } ){ Coupled{ Poisson Electron Hole } }
#else
#  sat / satT0: for VDD = 3..6 V the bias points (Vg,Vd) = (V,V), (V,V/2), (V/2,V);
#  Ieff = [I(V,V/2) + I(V/2,V)]/2 ; first point (2,2); path (V,V)->(V,V/2)->(V,V)->(V/2,V)
#  so that gate and drain never ramp in opposite directions
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V2_ }
    Goal{ Name="drain" Voltage=_V2_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V3_ }
    Goal{ Name="drain" Voltage=_V3_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V3_ }
    Goal{ Name="drain" Voltage=_H3_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V3_ }
    Goal{ Name="drain" Voltage=_V3_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_H3_ }
    Goal{ Name="drain" Voltage=_V3_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V4_ }
    Goal{ Name="drain" Voltage=_V4_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V4_ }
    Goal{ Name="drain" Voltage=_H4_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V4_ }
    Goal{ Name="drain" Voltage=_V4_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_H4_ }
    Goal{ Name="drain" Voltage=_V4_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V5_ }
    Goal{ Name="drain" Voltage=_V5_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V5_ }
    Goal{ Name="drain" Voltage=_H5_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_V5_ }
    Goal{ Name="drain" Voltage=_V5_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_H5_ }
    Goal{ Name="drain" Voltage=_V5_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_VEND_ }
    Goal{ Name="drain" Voltage=_VEND_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_VEND_ }
    Goal{ Name="drain" Voltage=_H6_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_VEND_ }
    Goal{ Name="drain" Voltage=_VEND_ } ){ Coupled{ Poisson Electron Hole } }
  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25
    Goal{ Name="gate"  Voltage=_H6_ }
    Goal{ Name="drain" Voltage=_VEND_ } ){ Coupled{ Poisson Electron Hole } }
#endif
}

#endif

