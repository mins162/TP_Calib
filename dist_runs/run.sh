#!/bin/bash
# Run this account's share of the cases.
#   ./run.sh            all cases, 5 at a time
#   ./run.sh 2 3        account 2 of 3 (every third case, starting with the second)
#   ./run.sh 2 3 4      same, 4 at a time
# Cases that already have a result in results/ (same inputs) are skipped, so it is safe to re-run.
cd "$(dirname "$0")" || exit 1
K=${1:-1}; N=${2:-1}; P=${3:-5}
command -v sdevice >/dev/null || { echo "sdevice is not on PATH (load the Sentaurus environment first)"; exit 1; }
mapfile -t ALL < <(ls cases/*_des.cmd 2>/dev/null | xargs -n1 basename | sed 's/_des\.cmd$//' | sort -V)
[ ${#ALL[@]} -gt 0 ] || { echo "no cases in cases/ (run make_cases.py on the main account)"; exit 1; }
MINE=()
for i in "${!ALL[@]}"; do (( i % N == K - 1 )) && MINE+=("${ALL[$i]}"); done
echo "account $K of $N: ${#MINE[@]} of ${#ALL[@]} cases, $P at a time: ${MINE[*]}"
printf '%s\n' "${MINE[@]}" | xargs -P "$P" -n 1 ./run_one.sh
echo "finished. results in dist_runs/results/ - now run ./push_results.sh"
