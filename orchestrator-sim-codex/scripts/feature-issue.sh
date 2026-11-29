#!/usr/bin/env bash
set -euo pipefail
umask 077
root=$(cd "$(dirname "$0")/.." && pwd)
git_root=$(git -C "$root" rev-parse --show-toplevel)
export GH_PROMPT_DISABLED=1
id=$1
state=$2
case "$id" in F1|F2|F3) tier=normal;; F4) tier=high;; *) exit 2;; esac
mkdir -p "$state"
ref="ea83947350278b3149e28dad0926c05607d6d8c4:orchestrator-sim-claude/evidence/runs/${id,,}.txt"
git -C "$git_root" show "$ref" >"$state/reference-issue.txt"
title=$(sed -n '2p' "$state/reference-issue.txt")
tail -n +4 "$state/reference-issue.txt" >"$state/issue.md"
if [[ -e "$state/feature.json" ]]; then
  number=$(jq -er .issue "$state/feature.json")
else
  matches=$(timeout 30s gh issue list -R yogex/lab --label sim:codex --state all --limit 100 --json number,title --jq "map(select(.title|startswith(\"$id: \")))")
  case "$(jq length <<<"$matches")" in
    0)
      jq -n --arg title "$title" --rawfile body "$state/issue.md" '{title:$title,body:$body,labels:["sim:codex"]}' >"$state/request.json"
      timeout 25s gh api --method POST repos/yogex/lab/issues --input "$state/request.json" >"$state/created.json"
      number=$(jq -er .number "$state/created.json")
      ;;
    1) number=$(jq -er '.[0].number' <<<"$matches");;
    *) echo 'Multiple issues matched the feature id.' >&2; exit 1;;
  esac
fi
jq -n --arg id "$id" --arg title "$title" --arg tier "$tier" --argjson issue "$number" \
  '{id:$id,title:$title,tier:$tier,issue:$issue}' >"$state/feature.tmp"
mv "$state/feature.tmp" "$state/feature.json"
timeout 25s gh api "repos/yogex/lab/issues/$number" >"$state/remote-issue.json"
jq -e --arg title "$title" --rawfile body "$state/issue.md" '.title==$title and .body==$body and any(.labels[];.name=="sim:codex")' "$state/remote-issue.json" >/dev/null
jq '{number,html_url,title,state}' "$state/remote-issue.json"
