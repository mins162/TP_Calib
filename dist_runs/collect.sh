#!/bin/bash
# MAIN ACCOUNT: fetch the result files of every runs/* branch into dist_runs/results/.
# Only files under dist_runs/results are taken; no merge commit, no branch switch.
cd "$(dirname "$0")" || exit 1
git fetch -q origin || exit 1
found=0
for b in $(git for-each-ref --format='%(refname:short)' 'refs/remotes/origin/runs/'); do
  if git cat-file -e "$b:dist_runs/results" 2>/dev/null; then
    git checkout "$b" -- results && echo "took results from $b" && found=1
  fi
done
[ $found -eq 1 ] || echo "no runs/* branch with results yet"
ls results/*_des.plt 2>/dev/null | wc -l | xargs echo "result files now in results/:"
echo "next: python3 merge_results.py          (dry run)   /   python3 merge_results.py --apply"
