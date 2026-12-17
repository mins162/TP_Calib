fset Dev  NMOS
fset Lg   10
fset Tox  0.0187
fset Lsd  5.0
fset Ltot [expr 2*$Lsd + $Lg]
fset G0   $Lsd
fset G1   [expr $Lsd + $Lg]

math coord.ucs
math numThreads= 4
AdvancedCalibration 2019.03
pdbSet Diffuse minT 500.0
pdbSet Mechanics StressHistory 0
pdbSet Mechanics EtchDepoRelax 0

line x location= 0.0   spacing= 0.002 tag= top
line x location= 0.1   spacing= 0.01
line x location= 0.6   spacing= 0.05
line x location= 2.0   spacing= 0.2
line x location= 6.0   spacing= 0.5  tag= bottom
line y location= 0.0      spacing= 0.5  tag= left
line y location= $G0      spacing= 0.05
line y location= $G1      spacing= 0.05
line y location= $Ltot    spacing= 0.5  tag= right
region Silicon xlo= top xhi= bottom ylo= left yhi= right
init field= Boron concentration= 1.35e15<cm-3> wafer.orient= 100 !DelayFullD

deposit material= {Oxide} type= isotropic thickness= 0.020

if { $Dev == "PMOS" } {
  implant Phosphorus dose= 4.0e13<cm-2> energy= 470<keV> tilt= 7 rotation= 0
  implant Phosphorus dose= 3.0e12<cm-2> energy= 250<keV> tilt= 7 rotation= 0
  implant Phosphorus dose= 1.5e12<cm-2> energy= 100<keV> tilt= 7 rotation= 0
} else {
  implant Boron dose= 2.5e13<cm-2> energy= 270<keV> tilt= 7 rotation= 0
  implant Boron dose= 1.0e13<cm-2> energy= 160<keV> tilt= 7 rotation= 0
  implant Boron dose= 5.0e12<cm-2> energy= 50<keV>  tilt= 7 rotation= 0
}
diffuse temperature= 1000<C> time= 30<min>
strip Oxide

diffuse temperature= 875<C> time= 60<min>
deposit material= {Oxide} type= isotropic thickness= $Tox
diffuse temperature= 950<C> time= 30<min>

deposit material= {PolySilicon} type= isotropic thickness= 0.30
mask name= gate segments= "0 $G0 $G1 $Ltot"
photo mask= gate thickness= 1.0
etch material= {PolySilicon} type= anisotropic thickness= 0.35
strip Photoresist
etch material= {Oxide} type= anisotropic thickness= [expr $Tox - 0.004]

deposit material= {Oxide} type= isotropic thickness= 0.015
diffuse temperature= 850<C> time= 30<min>

if { $Dev == "PMOS" } {
  implant Boron dose= 0.75e15<cm-2> energy= 10<keV> tilt= 7  rotation= 0
  implant Boron dose= 0.75e15<cm-2> energy= 10<keV> tilt= -7 rotation= 0
} else {
  implant Phosphorus dose= 0.5e15<cm-2> energy= 35<keV> tilt= 7  rotation= 0
  implant Phosphorus dose= 0.5e15<cm-2> energy= 35<keV> tilt= -7 rotation= 0
}

diffuse temperature= 1050<C> time= 10<s>

etch material= {Oxide} type= anisotropic thickness= 0.016

refinebox clear
line clear
pdbSet Grid AdaptiveField Refine.Abs.Error 1e37
pdbSet Grid AdaptiveField Refine.Rel.Error 1e10
pdbSet Grid AdaptiveField Refine.Target.Length 100.0
grid Adaptive set.Delaunay.type= boxmethod set.max.points= 1000000 set.max.neighbor.ratio= 1e6 \
     set.min.normal.size= 0.0005 set.normal.growth.ratio.2d= 1.3
refinebox name= Dev min= "-0.4 0" max= "3.0 $Ltot" \
     refine.fields= { NetActive } def.max.asinhdiff= 0.5 \
     refine.min.edge= "0.002 0.02" refine.max.edge= "0.2 0.5" adaptive
refinebox name= Chan min= "0 [expr $G0-1.0]" max= "0.3 [expr $G1+1.0]" \
     xrefine= "0.005 0.02 0.05" yrefine= "0.1" materials= {Silicon}
refinebox name= IF min= "-0.4 0" max= "0.05 $Ltot" \
     min.normal.size= 0.0008 normal.growth.ratio= 1.3 \
     interface.mat.pairs= {Silicon Oxide PolySilicon Oxide}
grid remesh

contact name= source box Silicon xlo= -0.01 xhi= 0.01 ylo= 0.3 yhi= [expr $G0-1.5]
contact name= drain  box Silicon xlo= -0.01 xhi= 0.01 ylo= [expr $G1+1.5] yhi= [expr $Ltot-0.3]
contact name= gate   box PolySilicon xlo= -0.45 xhi= [expr -$Tox-0.15] ylo= [expr $G0+0.2] yhi= [expr $G1-0.2]
if { $Dev == "PMOS" } {
  contact name= substrate box Silicon xlo= 0.5 xhi= 1.0 ylo= -0.01 yhi= 0.01
  contact bottom name= psub Silicon
} else {
  contact bottom name= substrate Silicon
}

struct tdr= n41
exit


