#!/usr/bin/env python3
"""Generate standalone sdevice cases (no SWB needed) from the preprocessed SWB node files.

  python3 make_cases.py                 # the 14 NMOS saturation nodes (default)
  python3 make_cases.py 104 105 98      # any single-device nodes

For every node N it reads ../ppN_des.cmd and ../ppN_des.par and writes
cases/nN_des.cmd and cases/nN.par.  Nodes that use an NMOS structure
(n41_fps.tdr / n49_fps.tdr) get the NMOS values of nmos_params.json; PMOS nodes
are copied unchanged.  The result file keeps the SWB name (nN_des.plt), so it can
be dropped back into the project with merge_results.py."""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TP = os.path.dirname(HERE)
NMOS_GRIDS = ("n41_fps.tdr", "n49_fps.tdr")
DEFAULT_NODES = list(range(104, 111)) + list(range(172, 179))   # NMOS sat, satT0 (30..150 C)


def scale_first(line, factor):
    """multiply the electron (first) value of '  X = e , h' by factor"""
    m = re.match(r"(\s*\w+\s*=\s*)([-+0-9.eE]+)(\s*,.*)", line)
    return "%s%.4e%s" % (m.group(1), float(m.group(2)) * factor, m.group(3))


def nmos_par(text, p):
    out, seen_cm = [], False
    for line in text.splitlines():
        s = line.strip()
        if re.match(r"(B|C)\s*=", s):
            line = scale_first(line, p["BC_scale_e"])
        elif re.match(r"delta\s*=", s):
            line = scale_first(line, p["delta_scale_e"])
        out.append(line)
        if s.startswith("ConstantMobility"):
            out.append("    mumax = %.4e , 4.705e+02" % p["mumax_e"])
            seen_cm = True
    text = "\n".join(out)
    if not seen_cm:                       # add the block before the last closing brace
        k = text.rstrip().rfind("}")
        text = (text[:k] + "  ConstantMobility {\n    mumax = %.4e , 4.705e+02\n  }\n}\n" % p["mumax_e"])
    return ("* NMOS-calibrated electrons (dist_runs/nmos_params.json): Qf=%s Dit=%s mumax_e=%g "
            "BC_scale_e=%g delta_scale_e=%g\n" % (p["Qf"], p["Dit"], p["mumax_e"], p["BC_scale_e"],
                                                  p["delta_scale_e"])) + text.rstrip() + "\n"


def main():
    nodes = [int(a) for a in sys.argv[1:]] or DEFAULT_NODES
    p = json.load(open(os.path.join(HERE, "nmos_params.json")))
    os.makedirs(os.path.join(HERE, "cases"), exist_ok=True)
    for n in nodes:
        cmd = open(os.path.join(TP, "pp%d_des.cmd" % n)).read()
        par = open(os.path.join(TP, "pp%d_des.par" % n)).read()
        if "System {" in cmd or "System{" in cmd:
            print("n%d: mixed-mode node, not supported - skipped" % n)
            continue
        grid = re.search(r'Grid\s*=\s*"([^"]+)"', cmd).group(1)
        is_n = grid in NMOS_GRIDS
        # sdevice is started in dist_runs/work/nN/ : grid three levels up, par in cases/
        cmd = re.sub(r'(Grid\s*=\s*")[^"]+(")', r"\g<1>../../../%s\g<2>" % grid, cmd)
        cmd = re.sub(r'(Parameter\s*=\s*")[^"]+(")', r"\g<1>../../cases/n%d.par\g<2>" % n, cmd)
        if is_n:
            cmd, k1 = re.subn(r"Charge\(\s*Conc=[-+0-9.eE]+\s*\)", "Charge( Conc=%s )" % p["Qf"], cmd)
            cmd, k2 = re.subn(r"(Uniform fromMidBandGap[^\n]*?Conc=)[-+0-9.eE]+", r"\g<1>%s" % p["Dit"], cmd)
            assert k1 == 1 and k2 == 2, (n, k1, k2)
            par = nmos_par(par, p)
        open(os.path.join(HERE, "cases", "n%d_des.cmd" % n), "w").write(cmd)
        open(os.path.join(HERE, "cases", "n%d.par" % n), "w").write(par)
        T = re.search(r"Temperature=([0-9.]+)", cmd).group(1)
        print("n%d: %s  T=%s K  grid=%s" % (n, "NMOS (calibrated values)" if is_n else "PMOS (unchanged)", T, grid))


if __name__ == "__main__":
    main()
