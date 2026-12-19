#!/bin/bash
# Commit the result files of this folder and push them to the remote-run branch.
# If this account cannot push to GitHub, it writes a tarball instead (see README).
set -u
cd "$(dirname "$0")"
git add results reference 2>/dev/null
git -c user.name="${GIT_AUTHOR_NAME:-remote-run}" -c user.email="${GIT_AUTHOR_EMAIL:-remote-run@localhost}" \
    commit -q -m "remote_run results from $(hostname) $(date '+%F %T')" && echo "committed"
if git push origin HEAD:remote-run; then echo "pushed to origin/remote-run"
else
  out=/tmp/remote_run_results_$(date +%m%d_%H%M).tar.gz
  tar czf "$out" --exclude='*.tdr' results && chmod a+r "$out"
  echo "push failed -> results packed in $out (copy it to the main account)"
fi
