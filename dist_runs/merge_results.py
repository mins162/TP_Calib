#!/usr/bin/env python3
"""MAIN ACCOUNT: put the collected results back into the SWB project.

  python3 merge_results.py            # dry run: show what would be copied
  python3 merge_results.py --apply    # copy results/nN_des.plt -> ../nN_des.plt

A result is taken only if it was computed from the case files that are in cases/
now (md5 in results/nN.info); stale ones are reported and skipped (--force takes
them anyway).  The plt files that get replaced are saved in backup/<time>/.
Note: only the .plt (currents) is replaced.  The SWB node status and its
ppN_des.cmd/.par still describe the old run."""
import glob
import hashlib
import os
import re
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
TP = os.path.dirname(HERE)
apply_, force = "--apply" in sys.argv, "--force" in sys.argv
bak = os.path.join(HERE, "backup", time.strftime("%Y%m%d_%H%M%S"))
n_ok = 0
for plt in sorted(glob.glob(os.path.join(HERE, "results", "n*_des.plt")),
                  key=lambda f: int(re.findall(r"n(\d+)_des", f)[-1])):
    c = os.path.basename(plt)[:-8]
    info = dict(l.strip().split("=", 1) for l in open(os.path.join(HERE, "results", c + ".info")) if "=" in l) \
        if os.path.exists(os.path.join(HERE, "results", c + ".info")) else {}
    try:
        cur = hashlib.md5(open(os.path.join(HERE, "cases", c + "_des.cmd"), "rb").read()
                          + open(os.path.join(HERE, "cases", c + ".par"), "rb").read()).hexdigest()
    except IOError:
        cur = None
    rows = open(plt).read().count("\n")
    state = "ok" if info.get("md5") == cur else "STALE (inputs changed since this run)"
    print("%-5s %-40s by %s@%s, %s s, %d lines" % (c, state, info.get("user", "?"), info.get("host", "?"),
                                                    info.get("wall_s", "?"), rows))
    if state != "ok" and not force:
        continue
    n_ok += 1
    if apply_:
        dst = os.path.join(TP, c + "_des.plt")
        if os.path.exists(dst):
            os.makedirs(bak, exist_ok=True)
            shutil.copy2(dst, bak)
        shutil.copy2(plt, dst)
print("%d result(s) %s" % (n_ok, "copied into %s (old files in %s)" % (TP, bak) if apply_
                           else "would be copied (dry run; add --apply)"))
