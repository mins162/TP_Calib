#!/usr/bin/env python3
"""Plot the NMOS saturation results collected in dist_runs/results/.

  python3 plot_results.py          -> dist_runs/results_plot.png

Left : effective drive current Ieff = [I(Vg=V, Vd=V/2) + I(Vg=V/2, Vd=V)]/2 of every
       received node versus VDD.
Right: Ieff at VDD = 5 V versus temperature, received results against the runs of the
       current deck on the main account (../nmos_calib/sat_rerun, finished nodes only)."""
import glob
import hashlib
import os
import re

import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
FINAL = os.path.join(os.path.dirname(HERE), "nmos_calib", "sat_rerun")
W = 10.0                                   # um, RO pull-down NMOS (W/L = 10/20)
VDDS = (3, 4, 5, 6)
TEMPS = (30, 50, 70, 90, 110, 130, 150)
INK, MUTED, GRID = "#191919", "#6b6b6b", "#e4e4e4"
COL = {"full": "#257de0", "mu0": "#f47230"}
NAME = {"full": "full model", "mu0": "mobility fixed in T"}


def node_info(n):
    return ("full", TEMPS[n - 104]) if 104 <= n <= 110 else ("mu0", TEMPS[n - 172])


def read_plt(path):
    txt = open(path).read()
    names = re.findall(r'"([^"]+)"', txt[txt.index("datasets"):txt.index("functions")])
    data = np.array(txt[txt.index("Data {") + 6:txt.rindex("}")].split(), dtype=float)
    return dict(zip(names, data.reshape(-1, len(names)).T))


def ieff(path):
    """{VDD: Ieff [uA]} or None if the file does not hold every bias point (unfinished run)"""
    try:
        s = read_plt(path)
        g, d, i = s["gate OuterVoltage"], s["drain OuterVoltage"], s["drain TotalCurrent"]
        out = {}
        for V in VDDS:
            hi = np.where((abs(g - V) < 1e-6) & (abs(d - V / 2.0) < 1e-6))[0]
            lo = np.where((abs(g - V / 2.0) < 1e-6) & (abs(d - V) < 1e-6))[0]
            out[V] = 0.5 * (abs(i[hi[0]]) + abs(i[lo[0]])) * W * 1e6
        return out
    except (IOError, IndexError, ValueError):
        return None


def load(folder):
    res = {}
    for f in glob.glob(os.path.join(folder, "n*_des.plt")):
        n = int(re.findall(r"n(\d+)_des\.plt$", f)[0])
        if 104 <= n <= 110 or 172 <= n <= 178:
            v = ieff(f)
            if v:
                res[n] = v
    return res


def style(ax):
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    for s in ("left", "bottom"):
        ax.spines[s].set_color("#b5b5b5")
    ax.tick_params(colors=MUTED, labelsize=10)
    ax.grid(axis="y", color=GRID, lw=0.8)
    ax.set_axisbelow(True)


def main():
    rec, fin = load(os.path.join(HERE, "results")), load(FINAL)
    if not rec:
        raise SystemExit("no finished result in results/")
    who = set()
    for n in rec:
        info = os.path.join(HERE, "results", "n%d.info" % n)
        if os.path.exists(info):
            who.update(l.split("=", 1)[1].strip() for l in open(info) if l.startswith("user="))
    fig, (a, b) = plt.subplots(1, 2, figsize=(12.4, 5.2), gridspec_kw={"width_ratios": [1, 1.05]})

    # ---- left: Ieff vs VDD of every received node
    ends = []
    for n in sorted(rec):
        kind, T = node_info(n)
        y = [rec[n][V] for V in VDDS]
        a.plot(VDDS, y, color=COL[kind], lw=2, ls="-" if kind == "full" else (0, (4, 2)),
               marker="o", ms=5.5, mfc=COL[kind] if kind == "full" else "white", mec=COL[kind], mew=1.5)
        ends.append([y[-1], "%d °C  (n%d)" % (T, n), COL[kind]])
    ends.sort()
    gap = 0.055 * ends[-1][0]
    pos = []
    for e in ends:                                     # keep end labels from touching
        pos.append(e[0] if not pos else max(e[0], pos[-1] + gap))
    for (y, txt, c), yl in zip(ends, pos):
        a.annotate(txt, xy=(6, y), xytext=(6.12, yl), fontsize=10, color=INK, va="center",
                   arrowprops=dict(arrowstyle="-", color=c, lw=0.8, shrinkA=0, shrinkB=2))
    a.set_xlim(2.8, 7.1)
    a.set_xticks(VDDS)
    a.set_ylim(0, 1.1 * max(pos))
    a.set_xlabel("VDD (V)", color=INK, fontsize=11)
    a.set_ylabel("NMOS Ieff (µA), W/L = 10/20 µm", color=INK, fontsize=11)
    a.set_title("Received runs: Ieff vs VDD", loc="left", color=INK, fontsize=12, fontweight="bold")
    h = [plt.Line2D([], [], color=COL["full"], lw=2, marker="o", ms=5.5, label=NAME["full"]),
         plt.Line2D([], [], color=COL["mu0"], lw=2, ls=(0, (4, 2)), marker="o", ms=5.5, mfc="white",
                    mew=1.5, label=NAME["mu0"])]
    a.legend(handles=h, loc="upper left", frameon=False, fontsize=10, labelcolor=INK)
    style(a)

    # ---- right: Ieff(5 V) vs temperature, received vs final calibration
    V = 5
    for kind, base in (("full", 104), ("mu0", 172)):
        ls = "-" if kind == "full" else (0, (4, 2))
        ft = [(TEMPS[n - base], fin[n][V]) for n in sorted(fin) if node_info(n)[0] == kind]
        if ft:
            b.plot(*zip(*ft), color=INK, lw=1.6, ls=ls, marker="s", ms=4.5,
                   mfc=INK if kind == "full" else "white", mec=INK, zorder=2)
        for n in sorted(rec):
            if node_info(n)[0] != kind:
                continue
            T, y = TEMPS[n - base], rec[n][V]
            b.plot([T], [y], marker="o", ms=10, ls="none", mfc=COL[kind] if kind == "full" else "white",
                   mec=COL[kind], mew=2, zorder=3)
            txt = "n%d\n" % n + ("%+.1f %% vs final" % (100 * (y / fin[n][V] - 1)) if n in fin
                                  else "final run pending")
            b.annotate(txt, xy=(T, y), xytext=(0, -12), textcoords="offset points", ha="center", va="top",
                       fontsize=9.5, color=INK, linespacing=1.25)
    b.set_xticks(TEMPS)
    b.set_xlim(12, 168)
    lo, hi = b.get_ylim()
    b.set_ylim(lo - 0.42 * (hi - lo), hi + 0.06 * (hi - lo))
    b.set_xlabel("Temperature (°C)", color=INK, fontsize=11)
    b.set_ylabel("NMOS Ieff at VDD = 5 V (µA)", color=INK, fontsize=11)
    b.set_title("Received vs final calibration, VDD = 5 V", loc="left", color=INK, fontsize=12,
                fontweight="bold")
    h = [plt.Line2D([], [], color=COL["full"], marker="o", ms=9, ls="none", mew=2, label="received, " + NAME["full"]),
         plt.Line2D([], [], color=COL["mu0"], marker="o", ms=9, ls="none", mfc="white", mew=2,
                    label="received, " + NAME["mu0"]),
         plt.Line2D([], [], color=INK, lw=1.6, marker="s", ms=4.5, label="final calibration, " + NAME["full"]),
         plt.Line2D([], [], color=INK, lw=1.6, ls=(0, (4, 2)), marker="s", ms=4.5, mfc="white",
                    label="final calibration, " + NAME["mu0"])]
    b.legend(handles=h, loc="lower left", frameon=False, fontsize=9.5, labelcolor=INK, ncol=2,
             columnspacing=1.5, handletextpad=0.6)
    style(b)

    stale = 0
    for n in rec:                                      # were the received runs made from the cases/ of now?
        try:
            info = dict(l.strip().split("=", 1) for l in open(os.path.join(HERE, "results", "n%d.info" % n)) if "=" in l)
            cur = hashlib.md5(open(os.path.join(HERE, "cases", "n%d_des.cmd" % n), "rb").read()
                              + open(os.path.join(HERE, "cases", "n%d.par" % n), "rb").read()).hexdigest()
            stale += info.get("md5") != cur
        except IOError:
            stale += 1
    note = ("%d of them run from OLDER case files than the ones in cases/ now (not to be merged)" % stale if stale
            else "all run from the case files in cases/")
    fig.text(0.012, 0.015,
             "Received: %d nodes%s; %s.\n"
             "Black: runs with the current deck in nmos_calib/sat_rerun, finished nodes only.   %% = received relative to those."
             % (len(rec), (" from " + ", ".join(sorted(who))) if who else "", note), fontsize=9, color=MUTED)
    fig.tight_layout(rect=(0, 0.07, 1, 1), w_pad=3)
    out = os.path.join(HERE, "results_plot.png")
    fig.savefig(out, dpi=160, facecolor="white")
    print("wrote", out)
    for n in sorted(rec):
        print("n%d %-4s %3d C  Ieff(3..6 V) = %s uA%s" % (
            (n,) + node_info(n) + ("  ".join("%.1f" % rec[n][v] for v in VDDS),
                                   "   final: " + "  ".join("%.1f" % fin[n][v] for v in VDDS) if n in fin else "")))


if __name__ == "__main__":
    main()
