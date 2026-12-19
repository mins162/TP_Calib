#!/bin/bash
# PMOS temperature sweep with tuned hole-mobility temperature exponents.
#   ./run.sh <sat|lin> <k> <Exponent> [jobs=5] [T1 T2 ... in K]
#   sat : W20/L20 PMOS, Isat/Ieff bias points for VDD 3-6 V  (RO delay / ZTC)
#   lin : W10/L10 PMOS, Id-Vg at Vd=-0.1 V                   (compare with measurement)
# jobs = how many sdevice licences this account may use at once.
# Baseline (no tuning) is k=1 Exponent=2.2.  Re-running skips finished cases.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
[ $# -lt 3 ] && { sed -n 2,8p "$0"; exit 1; }
MODE=$1; K=$2; E=$3; JOBS=${4:-5}; shift 3; [ $# -gt 0 ] && shift
if [ $# -gt 0 ]; then TEMPS="$*"
elif [ "$MODE" = sat ]; then TEMPS="303.15 323.15 343.15 363.15 383.15 403.15 423.15"
else TEMPS="303.15 323.15 343.15 363.15 373.15 383.15 403.15 413.15 423.15"; fi
command -v sdevice >/dev/null || [ "${DRYRUN:-0}" = 1 ] || { echo "sdevice not on PATH: source the Sentaurus setup first"; exit 1; }
for T in $TEMPS; do echo "$MODE $K $E $T"; done | xargs -P "$JOBS" -L 1 "$HERE/run_one.sh"
echo "--- finished. Next: python3 summarize.py ; ./push_results.sh"
