#!/bin/bash
# MAIN ACCOUNT: fetch the result files of every ztc/* branch into ztc_runs/results/.
# Only files under ztc_runs/results are taken; no merge commit, no branch switch.
cd "$(dirname "$0")" || exit 1
git fetch -q origin || exit 1
found=0
for b in $(git for-each-ref --format='%(refname:short)' 'refs/remotes/origin/ztc/'); do
  if git cat-file -e "$b:ztc_runs/results" 2>/dev/null; then
    git checkout "$b" -- results && echo "took results from $b" && found=1
  fi
done
[ $found -eq 1 ] || echo "no ztc/* branch with results yet"
ls results/*_des.plt 2>/dev/null | wc -l | xargs echo "result files now in results/:"
