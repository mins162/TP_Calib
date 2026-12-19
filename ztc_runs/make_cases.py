#!/usr/bin/env python3
"""Generate the standalone sdevice cases for the ZTC study (plan of 2026-12-19, priority 1).

  python3 make_cases.py

Writes cases/<name>_des.cmd, cases/<name>.par and cases/ORDER (the run order).

Templates (all with the current calibration, "TCAD default" = hole k=1):
  PMOS W20/L20 sat : ../pp94_des.cmd + ../pp94_des.par (SWB node 94, 30 C)
                     150 C uses the robust numerics posemi0036 needed at 423 K
                     (ErrRef, MinStep 1e-9, Iterations 20, the Vg-3/Vd-1.5 -> Vg-1.5/Vd-3 step split).
  NMOS W10/L20 sat : ../dist_runs/cases/n104_des.cmd + n104.par (Qf 8.9e11, mumax_e 220)
Both are 2-D without AreaFactor, so currents are per um of width and Resist is in Ohm*um.

Cases
  chk_R0, chk_R6e5     PMOS lin check (30 C, Vd = -0.1 V, Vg -> -6 V) for the Resist unit
  base_P_T150          PMOS default at 150 C (SWB n100 failed); 30/70/110 C = SWB n94/n96/n98,
                       NMOS default 30/70/110/150 C = nmos_calib/sat_rerun n104/n106/n108/n110
  B_P_dN<dN>_T<T>      NBTI: interface Charge Conc = 1.21e12 + dN
  A3_<D>_s<s>_T<T>     mobility T exponents (ConstantMobility Exponent, Lombardi k) times s
  A1_<D>_R<R>_T<T>     Resist = R Ohm*um on source and drain
"""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
TP = os.path.dirname(HERE)
CASES = os.path.join(HERE, "cases")
TEMPS = [30, 70, 110, 150]

P_CMD = open(os.path.join(TP, "pp94_des.cmd")).read().lstrip("\n")
P_PAR = open(os.path.join(TP, "pp94_des.par")).read().lstrip("\n")
N_CMD = open(os.path.join(TP, "dist_runs", "cases", "n104_des.cmd")).read().lstrip("\n")
N_PAR = open(os.path.join(TP, "dist_runs", "cases", "n104.par")).read().lstrip("\n")
GRID = {"P": "n32_fps.tdr", "N": "n49_fps.tdr"}


def sub1(pat, rep, s, flags=0):
    out, k = re.subn(pat, rep, s, flags=flags)
    assert k == 1, (pat, k)
    return out


def robust_150(cmd):
    """PMOS numerics that converged at 423 K (posemi0036 sat_k3_e2.2/T423.15)."""
    cmd = sub1(r"RHSmin=1e-10\s*\n\s*Notdamped=100 Iterations=30",
               "RHSmin=1e-10 ErrRef(Electron)=1e13 ErrRef(Hole)=1e10\n  Iterations=20", cmd)
    cmd = cmd.replace("MinStep=1e-6", "MinStep=1e-9")
    old = ('    Goal{ Name="gate"  Voltage=-1.5 }\n'
           '    Goal{ Name="drain" Voltage=-3.0 } ){ Coupled{ Poisson Electron Hole } }')
    new = ('    Goal{ Name="drain" Voltage=-3.0 } ){ Coupled{ Poisson Electron Hole } }\n'
           '  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-9 MaxStep=0.25\n'
           '    Goal{ Name="gate"  Voltage=-1.5 } ){ Coupled{ Poisson Electron Hole } }')
    assert cmd.count(old) == 1
    return cmd.replace(old, new)


def deck(dev, name, T, resist=None, qf=None):
    cmd = P_CMD if dev == "P" else N_CMD
    # sdevice runs in ztc_runs/work/<name>/ : grid three levels up, par in cases/
    cmd = sub1(r'(Grid\s*=\s*")[^"]+(")', r"\g<1>../../../%s\g<2>" % GRID[dev], cmd)
    cmd = sub1(r'(Parameter\s*=\s*")[^"]+(")', r"\g<1>../../cases/%s.par\g<2>" % name, cmd)
    cmd = sub1(r'(Plot\s*=\s*")[^"]+(")', r"\g<1>%s_des.tdr\g<2>" % name, cmd)
    cmd = sub1(r'(Current\s*=\s*")[^"]+(")', r"\g<1>%s_des.plt\g<2>" % name, cmd)
    cmd = sub1(r'(Output\s*=\s*")[^"]+(")', r"\g<1>%s_des.log\g<2>" % name, cmd)
    cmd = sub1(r"Temperature=[0-9.]+", "Temperature=%.2f" % (T + 273.15), cmd)
    if resist is not None:
        for e in ("source", "drain"):
            cmd = sub1(r'(\{ Name="%s"\s+Voltage=0\.0) \}' % e, r"\g<1> Resist=%g }" % resist, cmd)
    if qf is not None:
        cmd = sub1(r"Charge\( Conc=[0-9.e+]+ \)", "Charge( Conc=%.4g )" % qf, cmd)
    if dev == "P" and T == 150:
        cmd = robust_150(cmd)
    return cmd


def par_scaled(dev, s):
    """Mobility temperature exponents times s: ConstantMobility Exponent (2.5, 2.2) and
    Lombardi k (1, 1); all other values are the calibration's (30 C changes < 0.6 %)."""
    par = P_PAR if dev == "P" else N_PAR
    hdr = "* ZTC plan A3: mobility temperature exponents scaled by s = %g\n" % s
    par = sub1(r"(EnormalDependence \{\n)", r"\g<1>    k     = %g , %g\n" % (s, s), par)
    exp = "    Exponent = %g , %g\n" % (2.5 * s, 2.2 * s)
    if "ConstantMobility" in par:
        par = sub1(r"(ConstantMobility \{\n(?:.*\n)*?)(  \})", r"\g<1>%s\g<2>" % exp, par)
    else:
        par = sub1(r"\n\}\s*$", "\n  ConstantMobility {\n%s  }\n}\n" % exp, par)
    return hdr + par


def alt_deck(cmd, dev, level=1):
    """Fallback deck (run_one.sh tries it once if the main deck fails to converge).
    Same physics and the same 13 bias points, but (V/2, V) points are reached by turning
    the gate on from the off state (drain biased at Vg = 0 first), not by turning it off
    from (V, V/2), which is where B_P_dN5.4e10_T70 and base_P_T150 stopped; plus the
    robust numerics of the 150 C decks."""
    sg = -1 if dev == "P" else 1
    if "ErrRef(Electron)=1e13 ErrRef(Hole)=1e10" not in cmd:
        cmd = re.sub(r"RHSmin=1e-10[^\n]*\n\s*Notdamped=100 Iterations=30",
                     "RHSmin=1e-10 ErrRef(Electron)=1e13 ErrRef(Hole)=1e10\n  Iterations=20", cmd)
        cmd = re.sub(r"\n\s*ErrRef\(Electron\)=1e13\n\s*ErrRef\(Hole\)=1e13", "", cmd)
    assert "Iterations=20" in cmd, dev

    def q(**goals):
        g = "".join('    Goal{ Name="%s"%s Voltage=%.1f }\n' % (k, " " * (6 - len(k)), sg * v)
                    for k, v in goals.items())
        return ("  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-9 MaxStep=0.25\n"
                + g.rstrip("\n") + " ){ Coupled{ Poisson Electron Hole } }\n")
    # (1.5, 3) from the off state: drain first (alt, alt2) or gate first (alt3; A3_P_s0.5_T150
    # stopped right after Vg left 0 V with Vd = -3 V at 150 C on the alt deck)
    steps = [q(gate=1.5), q(drain=3.0)] if level == 3 else [q(drain=3.0), q(gate=1.5)]
    steps += [
             q(gate=2.0, drain=4.0), q(gate=2.5, drain=5.0), q(gate=3.0, drain=6.0),
             q(drain=3.0), q(drain=1.5)]                       # (3, 3), (3, 1.5)
    if level == 1:
        steps += [q(gate=2.0, drain=2.0),
                  q(gate=4.0, drain=4.0), q(drain=2.0),
                  q(gate=5.0, drain=5.0), q(drain=2.5),
                  q(gate=6.0, drain=6.0), q(drain=3.0)]
    else:
        # alt2, alt3: |Vg| only increases from here; (2, 2) (VDD = 2 V, not used for I_eff) is dropped.
        # B_P_dN3.0e11_T150 stopped on the alt ramp (3, 1.5) -> (2, 2).
        steps += [q(gate=4.0, drain=2.0), q(drain=4.0),
                  q(gate=5.0, drain=2.5), q(drain=5.0),
                  q(gate=6.0, drain=3.0), q(drain=6.0)]
    solve = ("Solve {\n"
             "  Coupled( Iterations=100 LineSearchDamping=1e-8 ){ Poisson }\n"
             "  Coupled{ Poisson Electron Hole }\n\n" + "".join(steps) + "}\n")
    return re.sub(r"Solve \{.*\Z", solve, cmd, flags=re.S)


def check_deck(name, resist):
    """PMOS L20 linear point: Vd = -0.1 V, Vg ramped to -6 V, 30 C."""
    cmd = deck("P", name, 30, resist=resist)
    solve = ('Solve {\n'
             '  Coupled( Iterations=100 LineSearchDamping=1e-8 ){ Poisson }\n'
             '  Coupled{ Poisson Electron Hole }\n'
             '  Quasistationary( InitialStep=0.05 Increment=1.5 MinStep=1e-6 MaxStep=0.25\n'
             '    Goal{ Name="drain" Voltage=-0.1 } ){ Coupled{ Poisson Electron Hole } }\n'
             '  Quasistationary( InitialStep=0.02 Increment=1.5 MinStep=1e-6 MaxStep=0.05\n'
             '    Goal{ Name="gate"  Voltage=-6.0 } ){ Coupled{ Poisson Electron Hole } }\n'
             '}\n')
    return re.sub(r"Solve \{.*\Z", solve, cmd, flags=re.S)


def main():
    os.makedirs(CASES, exist_ok=True)
    cases = []          # (name, cmd, par)

    def add(name, cmd, par):
        cases.append((name, cmd, par))

    add("chk_R0", check_deck("chk_R0", None), P_PAR)
    add("chk_R6e5", check_deck("chk_R6e5", 6e5), P_PAR)
    add("base_P_T150", deck("P", "base_P_T150", 150), P_PAR)
    for dn in ("2.4e10", "5.4e10", "1.01e11", "3.0e11"):
        for T in TEMPS:
            n = "B_P_dN%s_T%d" % (dn, T)
            add(n, deck("P", n, T, qf=1.21e12 + float(dn)), P_PAR)
    for s in (0.5, 0.25):
        for dev in "PN":
            for T in TEMPS:
                n = "A3_%s_s%g_T%d" % (dev, s, T)
                add(n, deck(dev, n, T), par_scaled(dev, s))
    for R in ("6e5", "2e5", "2e6"):
        for dev in "PN":
            for T in TEMPS:
                n = "A1_%s_R%s_T%d" % (dev, R, T)
                add(n, deck(dev, n, T, resist=float(R)), P_PAR if dev == "P" else N_PAR)

    for f in os.listdir(CASES):
        os.remove(os.path.join(CASES, f))
    for name, cmd, par in cases:
        open(os.path.join(CASES, name + "_des.cmd"), "w").write(cmd)
        open(os.path.join(CASES, name + ".par"), "w").write(par)
        if not name.startswith("chk_"):
            dev = name.split("_")[1]
            open(os.path.join(CASES, name + "_alt.cmd"), "w").write(alt_deck(cmd, dev))
            open(os.path.join(CASES, name + "_alt2.cmd"), "w").write(alt_deck(cmd, dev, 2))
            open(os.path.join(CASES, name + "_alt3.cmd"), "w").write(alt_deck(cmd, dev, 3))
    # chk_* are run first on the main account; ORDER holds the cases run.sh splits
    with open(os.path.join(CASES, "ORDER"), "w") as f:
        f.write("\n".join(n for n, _, _ in cases if not n.startswith("chk_")) + "\n")
    print("%d cases (%d in ORDER) written to cases/" % (len(cases), len(cases) - 2))


if __name__ == "__main__":
    main()
