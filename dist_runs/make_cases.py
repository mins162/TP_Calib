#!/usr/bin/env python3
"""Generate standalone sdevice cases (no SWB needed) from preprocessed deck files.

  python3 make_cases.py                       # the 14 NMOS saturation nodes (default)
  python3 make_cases.py 104 105               # selected nodes
  python3 make_cases.py --src .. 98 99        # take ppN_des.* from another folder

For every node N it reads SRC/ppN_des.cmd and SRC/ppN_des.par and writes
cases/nN_des.cmd and cases/nN.par.  The physics is copied unchanged; only the paths of
the grid and parameter files are rewritten.  The default SRC is ../nmos_calib/sat_rerun,
the decks preprocessed from the current IdVg_des.cmd / sdevice.par with the final NMOS
calibration (nmos_calib/make_pp.sh).  The result file keeps the SWB name (nN_des.plt)."""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TP = os.path.dirname(HERE)
DEFAULT_SRC = os.path.join(TP, "nmos_calib", "sat_rerun")
DEFAULT_NODES = list(range(104, 111)) + list(range(172, 179))   # NMOS sat, satT0 (30..150 C)


def main():
    args = sys.argv[1:]
    src = DEFAULT_SRC
    if "--src" in args:
        k = args.index("--src")
        src = os.path.abspath(args[k + 1])
        del args[k:k + 2]
    nodes = [int(a) for a in args] or DEFAULT_NODES
    os.makedirs(os.path.join(HERE, "cases"), exist_ok=True)
    for n in nodes:
        cmd = open(os.path.join(src, "pp%d_des.cmd" % n)).read().lstrip("\n")
        par = open(os.path.join(src, "pp%d_des.par" % n)).read().lstrip("\n")
        if "System {" in cmd or "System{" in cmd:
            print("n%d: mixed-mode node, not supported - skipped" % n)
            continue
        grid = os.path.basename(re.search(r'Grid\s*=\s*"([^"]+)"', cmd).group(1))
        if not os.path.exists(os.path.join(TP, grid)):
            raise SystemExit("n%d: structure file %s is not in the project folder" % (n, grid))
        # sdevice is started in dist_runs/work/nN/ : grid three levels up, par in cases/
        cmd, k1 = re.subn(r'(Grid\s*=\s*")[^"]+(")', r"\g<1>../../../%s\g<2>" % grid, cmd)
        cmd, k2 = re.subn(r'(Parameter\s*=\s*")[^"]+(")', r"\g<1>../../cases/n%d.par\g<2>" % n, cmd)
        assert k1 == 1 and k2 == 1, (n, k1, k2)
        open(os.path.join(HERE, "cases", "n%d_des.cmd" % n), "w").write(cmd)
        open(os.path.join(HERE, "cases", "n%d.par" % n), "w").write(par)
        T = re.search(r"Temperature=([0-9.]+)", cmd).group(1)
        qf = re.search(r"Charge\(\s*Conc=([-+0-9.eE]+)", cmd)
        mu = re.search(r"mumax\s*=\s*([-+0-9.eE]+)", par)
        print("n%d: T=%s K  grid=%s  Qf=%s  mumax_e=%s" % (
            n, T, grid, qf.group(1) if qf else "-", ("%g" % float(mu.group(1))) if mu else "default"))


if __name__ == "__main__":
    main()
