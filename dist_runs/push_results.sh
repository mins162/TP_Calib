#!/bin/bash
# Commit the new files in results/ and push them to the branch runs/<name> on GitHub.
#   ./push_results.sh [name]      name defaults to the account name
cd "$(dirname "$0")" || exit 1
name=${1:-$USER}
git add results
if git diff --cached --quiet -- results; then echo "nothing new in results/"; exit 0; fi
files=$(git diff --cached --name-only -- results | grep '_des.plt$' | xargs -n1 basename | sed 's/_des.plt//' | tr '\n' ' ')
git -c user.name="${GIT_AUTHOR_NAME:-$(git config user.name || echo "$USER")}" \
    -c user.email="${GIT_AUTHOR_EMAIL:-$(git config user.email || echo "$USER@$(hostname -s)")}" \
    commit -q -m "dist_runs: results from $name ($files)" -- results || exit 1
git push origin "HEAD:refs/heads/runs/$name" && echo "pushed to branch runs/$name"
