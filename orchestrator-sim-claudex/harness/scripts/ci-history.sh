#!/usr/bin/env bash
# CI results for every PR carrying the configured label, from GitHub's REST API (gh api).
# Usage: ci-history.sh > ci.json   Prints [] when gh can't reach the API.
source "$(dirname "$0")/lib.sh"
repo=$(git -C "$CLAUDEX_ROOT" remote get-url origin | sed -E 's#.*github.com[:/]([^/]+/[^/.]+)(\.git)?$#\1#; s#.*/git/([^/]+/[^/]+)$#\1#')
label=$(cfg .label)
gh api "repos/$repo/issues?labels=$label&state=all&per_page=100" >/dev/null 2>&1 || { echo '[]'; exit 0; }
gh api "repos/$repo/issues?labels=$label&state=all&per_page=100" --jq '[.[] | select(.pull_request) | .number]' | jq -r '.[]' | while read -r n; do
  pr=$(gh api "repos/$repo/pulls/$n" --jq '{number, title, branch: .head.ref, merged, state}')
  br=$(jq -r .branch <<<"$pr")
  runs=$(gh api "repos/$repo/actions/runs?branch=$br&event=pull_request&per_page=100" --jq '[.workflow_runs[] | {id, conclusion, url: .html_url, created_at}]')
  jq -c --argjson runs "$runs" '. + {ci_runs: $runs, failed_ci_runs: ([$runs[] | select(.conclusion == "failure")] | length)}' <<<"$pr"
done | jq -s .
