#!/usr/bin/env bash
# After a merge to main: bring every open PR up to date with main and rerun its CI. Never merges.
# Plain PRs use GitHub's update-branch. Stacks (PR chains) are rebased onto main branch by branch,
# because a stack must keep linear history to be mergeable. Needs REPO, gh auth, a full checkout.
set -u
prs=$(gh pr list -R "$REPO" --state open --json number,headRefName,baseRefName)
git fetch -q origin
child_of() { jq -r --arg b "$1" '[.[] | select(.baseRefName==$b)][0].headRefName // empty' <<<"$prs"; }
num_of() { jq -r --arg b "$1" '.[] | select(.headRefName==$b) | .number' <<<"$prs"; }
ci() { gh workflow run factory-ci.yml -R "$REPO" --ref "$1"; }

for bottom in $(jq -r '.[] | select(.baseRefName=="main") | .headRefName' <<<"$prs"); do
  n=$(num_of "$bottom")
  [ "$(git rev-list --count "origin/$bottom..origin/main")" = 0 ] && { echo "#$n up to date"; continue; }
  chain=$bottom c=$bottom
  while c=$(child_of "$c"); [ -n "$c" ]; do chain="$chain $c"; done
  if [ "$chain" = "$bottom" ]; then
    if gh api -X PUT "repos/$REPO/pulls/$n/update-branch" >/dev/null 2>&1; then
      sleep "${UPDATE_WAIT:-5}"; ci "$bottom"; echo "#$n updated, CI started"   # GITHUB_TOKEN pushes don't trigger CI
    else
      gh pr comment "$n" -R "$REPO" --body "Could not update this branch from main automatically (conflict?). Resolve conflicts, then CI will rerun."
    fi
    continue
  fi
  # Stack: rebase each branch onto its rebased parent, cutting at the parent's old tip.
  new=origin/main old="" ok=1
  for b in $chain; do
    if [ -z "$old" ]; then git checkout -q -B "$b" "origin/$b" && git rebase -q origin/main || ok=0
    else git checkout -q -B "$b" "origin/$b" && git rebase -q --onto "$new" "$old" || ok=0; fi
    [ $ok = 1 ] || { git rebase --abort 2>/dev/null; break; }
    old=origin/$b new=$b
  done
  if [ $ok = 1 ] && git push -q --atomic --force-with-lease origin $chain; then
    for b in $chain; do ci "$b"; done; echo "stack $chain rebased onto main, CI started"
  else
    gh pr comment "$n" -R "$REPO" --body "Could not rebase this stack onto main automatically (conflict?). Use the Rebase stack button or \`gh stack rebase\`, then CI will rerun."
  fi
done
