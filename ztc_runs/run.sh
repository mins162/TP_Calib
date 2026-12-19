#!/bin/bash
# Run this server's share of the ZTC cases (list and order in cases/ORDER).
#   ./run.sh            all cases, 5 at a time
#   ./run.sh 2 2        server 2 of 2 (every second case, starting with the second)
#   ./run.sh 2 2 4      same, 4 at a time
# Cases that already have a result in results/ (same inputs) are skipped, so it is safe to re-run.
cd "$(dirname "$0")" || exit 1
K=${1:-1}; N=${2:-1}; P=${3:-5}
command -v sdevice >/dev/null || { echo "sdevice is not on PATH (load the Sentaurus environment first)"; exit 1; }
mapfile -t ALL < <(grep -v '^\s*$' cases/ORDER)
[ ${#ALL[@]} -gt 0 ] || { echo "cases/ORDER is empty (run make_cases.py on the main account)"; exit 1; }
MINE=()
for i in "${!ALL[@]}"; do (( i % N == K - 1 )) && MINE+=("${ALL[$i]}"); done
echo "server $K of $N: ${#MINE[@]} of ${#ALL[@]} cases, $P at a time: ${MINE[*]}"
printf '%s\n' "${MINE[@]}" | xargs -P "$P" -n 1 ./run_one.sh
echo "finished. results in ztc_runs/results/ - now run ./push_results.sh"
