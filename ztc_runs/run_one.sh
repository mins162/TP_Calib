#!/bin/bash
# run one case (called by run.sh):  ./run_one.sh n104
cd "$(dirname "$0")" || exit 1
c=$1
[ -f "cases/${c}_des.cmd" ] || { echo "$c: no such case"; exit 1; }
md5=$(cat "cases/${c}_des.cmd" "cases/${c}.par" | md5sum | cut -d' ' -f1)
if [ -f "results/${c}_des.plt" ] && grep -q "^md5=$md5$" "results/${c}.info" 2>/dev/null; then
  echo "$c: result already there for these inputs - skipped"; exit 0
fi
mkdir -p "work/$c" results
cd "work/$c" || exit 1
ok=0
# decks tried in turn after a convergence failure: main, then the fallbacks that exist
DECKS=(main); for d in alt alt2 alt3; do [ -f "../../cases/${c}_${d}.cmd" ] && DECKS+=($d); done
deckfile() { [ $1 = main ] && echo "../../cases/${c}_des.cmd" || echo "../../cases/${c}_$1.cmd"; }
# an earlier run of this case already failed with some decks here: skip those
k=0; while [ $k -lt $(( ${#DECKS[@]} - 1 )) ] && [ -d "failed_${DECKS[$k]}" ]; do k=$((k+1)); done
# the last attempt (deck k) stopped on convergence but was never moved aside
if [ $k -lt $(( ${#DECKS[@]} - 1 )) ] && grep -q "Step-size less than MinStep" "$c.out" 2>/dev/null; then
  mkdir -p "failed_${DECKS[$k]}" && mv -f "$c.out" "${c}_des.plt" "${c}_des.log" "failed_${DECKS[$k]}/" 2>/dev/null
  k=$((k+1))
fi
deck=${DECKS[$k]}; cmdfile=$(deckfile $deck)
for try in $(seq 1 60); do
  rm -f "${c}_des.plt"
  t0=$(date +%s)
  echo "$c: start (try $try, $deck deck) $(date '+%H:%M:%S')"
  sdevice "$cmdfile" > "$c.out" 2>&1
  rc=$?
  if [ $rc -eq 0 ] && grep -q "simulation finished" "$c.out" && [ -s "${c}_des.plt" ]; then ok=1; break; fi
  # licence hiccup (all seats busy / server unreachable): wait and try again
  if grep -qE "FlexNet Licensing error|Error checking .* licenses" "$c.out"; then sleep 90; continue; fi
  # convergence failure: keep the output, then go on to the next deck
  if [ $k -lt $(( ${#DECKS[@]} - 1 )) ]; then
    mkdir -p "failed_$deck" && mv -f "$c.out" "${c}_des.plt" "${c}_des.log" "failed_$deck/" 2>/dev/null
    k=$((k+1)); echo "$c: $deck deck did not converge - trying ${DECKS[$k]}"
    deck=${DECKS[$k]}; cmdfile=$(deckfile $deck); continue
  fi
  break
done
if [ $ok -eq 1 ]; then
  cp "${c}_des.plt" "../../results/${c}_des.plt"
  { echo "case=$c"; echo "md5=$md5"; echo "user=$USER"; echo "host=$(hostname -s)";
    echo "finished=$(date '+%Y-%m-%d %H:%M:%S')"; echo "wall_s=$(( $(date +%s) - t0 ))"; echo "deck=$deck"; } > "../../results/${c}.info"
  echo "$c: done in $(( $(date +%s) - t0 )) s"
else
  echo "$c: FAILED (see ztc_runs/work/$c/$c.out)"; tail -n 4 "$c.out" | sed "s/^/    /"
  exit 1
fi
