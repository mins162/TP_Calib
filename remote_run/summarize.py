#!/usr/bin/env python3
"""Summarise remote_run results (plain Python 3.6+, no numpy needed).

  python3 summarize.py            # every results/<tag> folder
  python3 summarize.py sat_k3_e2.2

sat tags: Isat and Ieff = [I(V,V/2)+I(V/2,V)]/2 of the W20/L20 PMOS for VDD 3-6 V,
          then stage delay with the NMOS from reference/nmos_ieff.csv and the
          period ratio P(T)/P(30 C), next to the untuned baseline.
lin tags: |Vth| (max-gm), gm_max and |Id|(Vg=-6 V) of the W10/L10 PMOS.
Writes results/<tag>/summary.csv.
"""
import csv, glob, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
CL = 3.45e-13 / 18.7e-7 * (10 * 20 + 20 * 20) * 1e-8      # next-stage gate C [F]
VDDS = (3, 4, 5, 6)

def plt(path):
    s = open(path).read()
    names = re.findall(r'"([^"]+)"', s[s.index('datasets'):s.index('functions')])
    vals = [float(x) for x in s[s.index('Data {') + 6:s.rindex('}')].split()]
    n = len(names)
    return {nm: vals[i::n] for i, nm in enumerate(names)}

def cases(tag):
    out = {}
    for d in glob.glob(os.path.join(HERE, 'results', tag, 'T*')):
        p = os.path.join(d, 'case_des.plt')
        if os.path.exists(p) and os.path.getsize(p) > 0:
            out[round(float(os.path.basename(d)[1:]) - 273.15)] = p
    return out

def sat_points(path, W=20.0, sign=-1):
    s = plt(path); g = s['gate OuterVoltage']; d = s['drain OuterVoltage']; i = s['drain TotalCurrent']
    def at(vg, vd):
        for a, b, c in zip(g, d, i):
            if abs(a - vg) < 1e-6 and abs(b - vd) < 1e-6:
                return abs(c) * W
        return None
    r = {}
    for V in VDDS:
        v = sign * V; isat, ih, il = at(v, v), at(v, v / 2.0), at(v / 2.0, v)
        r[V] = (isat, None if ih is None or il is None else (ih + il) / 2)
    return r

def read_ref(name):
    r = {}
    p = os.path.join(HERE, 'reference', name)
    if not os.path.exists(p): return r
    for row in csv.DictReader(open(p)):
        r.setdefault(int(row['T_C']), {})[int(row['VDD_V'])] = float(row['Ieff_A'])
    return r

def do_sat(tag):
    cs = cases(tag); nm = read_ref('nmos_ieff.csv'); base = read_ref('pmos_baseline_ieff.csv')
    res = {T: sat_points(p) for T, p in sorted(cs.items())}
    with open(os.path.join(HERE, 'results', tag, 'summary.csv'), 'w') as f:
        f.write('T_C,VDD_V,Isat_A,Ieff_A\n')
        for T in sorted(res):
            for V in VDDS:
                a, b = res[T][V]
                f.write('%d,%d,%s,%s\n' % (T, V, '' if a is None else '%.6e' % a, '' if b is None else '%.6e' % b))
    def td(ip, T, V):
        return None if ip is None or T not in nm else 0.5 * (CL * V / (2 * ip) + CL * V / (2 * nm[T][V]))
    print('\n== %s : PMOS Ieff (uA) and period ratio P(T)/P(30C)   [baseline ratio in brackets]' % tag)
    t30 = {V: td(res[30][V][1], 30, V) for V in VDDS} if 30 in res else {}
    b30 = {V: td(base[30][V], 30, V) for V in VDDS} if 30 in base else {}
    for T in sorted(res):
        line = '%4d C ' % T
        for V in VDDS:
            ie = res[T][V][1]; t = td(ie, T, V)
            rt = '  n/a ' if t is None or not t30.get(V) else '%.3f' % (t / t30[V])
            bt = td(base[T][V], T, V) / b30[V] if T in base and b30 else None
            line += '| %dV %s uA  %s [%s] ' % (V, ' n/a ' if ie is None else '%6.2f' % (ie * 1e6), rt, ' n/a ' if bt is None else '%.3f' % bt)
        print(line)
    if 30 not in res: print('   (30 C case missing: no ratio)')
    print('   ratio > 1 : slower when hot.  VDD where the ratio crosses 1 is the ZTC point.')

def do_lin(tag):
    cs = cases(tag); rows = []
    for T, p in sorted(cs.items()):
        s = plt(p); vg = s['gate OuterVoltage']; i = [abs(x) * 10.0 for x in s['drain TotalCurrent']]
        k0 = vg.index(max(vg)); vg = vg[k0:]; i = i[k0:]
        best = (0, None, None)
        for j in range(1, len(vg) - 1):
            if vg[j + 1] == vg[j - 1]: continue
            gm = abs((i[j + 1] - i[j - 1]) / (vg[j + 1] - vg[j - 1]))
            if gm > best[0]: best = (gm, vg[j], i[j])
        gm, v0, i0 = best
        rows.append((T, abs(v0 + i0 / gm), gm * 1e6, i[-1] * 1e6))
    with open(os.path.join(HERE, 'results', tag, 'summary.csv'), 'w') as f:
        f.write('T_C,absVth_V,gm_max_uS,absId_Vg-6_uA\n')
        for r in rows: f.write('%d,%.4f,%.4f,%.4f\n' % r)
    print('\n== %s : W10/L10 lin Id-Vg\n   T(C)  |Vth|(V)  gm_max(uS)  |Id|(-6V)(uA)' % tag)
    for r in rows: print('   %4d   %.3f     %.3f       %.3f' % r)
    print('   measured: 30C 2.505/1.878/4.198   100C 2.445/0.997/3.222   140C 2.30/0.91/3.08')

if __name__ == '__main__':
    tags = sys.argv[1:] or sorted(os.path.basename(d) for d in glob.glob(os.path.join(HERE, 'results', '*')) if os.path.isdir(d))
    if not tags: print('no results yet')
    for t in tags:
        if not cases(t): print('%s: no finished case' % t); continue
        (do_sat if t.startswith('sat') else do_lin)(t)
