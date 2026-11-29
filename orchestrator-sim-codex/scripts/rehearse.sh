#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export SIM_STATE="$work"
case_route() {
  local name=$1 flow=$2 stubs=$3 expression=$4
  shift 4
  printf '%s\n' "$stubs" >"$work/$name.json"
  "$root/scripts/archon.sh" run "$flow" --dry-run --stubs "$work/$name.json" --default-stubs --json "$@" >"$work/$name.result"
  jq -e "$expression" "$work/$name.result" >/dev/null
  jq -r --arg name "$name" '[$name,.outcome,([.trace[]|select(.state!="skipped")|.nodeId]|join(","))]|@tsv' "$work/$name.result"
}

case_route no-go codex-build '{"g1":{"status":"no-go"}}' \
  '.outcome=="cancelled" and any(.trace[];.nodeId=="no-go") and all(.trace[];.nodeId!="worktree")'
case_route normal-merge codex-ship '{"g1":{"status":"go"},"checks":{"status":"green"},"review":{"status":"approve"},"pull-request":{"status":"open"},"ci":{"status":"green"},"merge-gate":{"decision":"approve","text":"rehearsal"},"merge":{"status":"merged"}}' \
  '.outcome=="completed" and any(.trace[];.nodeId=="merge" and .state=="stubbed")'
case_route review-rejected codex-ship '{"g1":{"status":"go"},"checks":{"status":"green"},"review":{"status":"changes_requested"}}' \
  '.outcome=="cancelled" and any(.trace[];.nodeId=="rejected-review") and all(.trace[];.nodeId!="pull-request")'
case_route ci-red codex-ship '{"g1":{"status":"go"},"checks":{"status":"green"},"review":{"status":"approve"},"pull-request":{"status":"open"},"ci":{"status":"red"}}' \
  '.outcome=="cancelled" and any(.trace[];.nodeId=="ci-red") and all(.trace[];.nodeId!="merge")'
case_route fix-handoff codex-ci-fix '{"reserve":{"status":"ready"},"repair":{"decision":"approve","text":"rehearsal"},"validate":{"status":"ready"}}' \
  '.outcome=="completed" and any(.trace[];.nodeId=="repair") and any(.trace[];.nodeId=="validate")'
case_route f4-park codex-build '{"g1":{"status":"go"},"worktree":{"status":"park"}}' \
  '.outcome=="cancelled" and any(.trace[];.nodeId=="park-high") and all(.trace[];.nodeId!="spec-handoff")'
case_route eval codex-eval '{"g1":{"status":"go"},"journeys":{"status":"complete"},"scorecard":{"status":"written"},"publish":{"status":"published"}}' \
  '.outcome=="completed" and any(.trace[];.nodeId=="publish" and .state=="stubbed")'
