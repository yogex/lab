#!/usr/bin/env bash
# Parse a brief (stdin). First line: FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN].
# Prints {"feature","issue","tier","harden","harden_why","harden_plan","harden_build","harden_review",
#         "app_dir","spec_dir","base"} with paths from the config.
# HARDEN is on when the first line says so, or when the brief matches a configured
# harden keyword (whole words). Only the brief or the rule can turn it on; nothing turns it off.
# A HARDEN brief must be TIER high.
source "$(dirname "$0")/lib.sh"
brief="$(cat)"; first="$(head -1 <<<"$brief")"
[[ "$first" =~ ^FEATURE\ ([^ ]+)\ ISSUE\ \#([0-9]+)\ TIER\ (normal|high)(\ HARDEN)?[[:space:]]*$ ]] \
  || { echo '{"error":"bad brief first line"}'; exit 1; }
feat="${BASH_REMATCH[1]}"; issue="${BASH_REMATCH[2]}"; tier="${BASH_REMATCH[3]}"
harden=false; why=""
[ -n "${BASH_REMATCH[4]}" ] && { harden=true; why="brief"; }
if [ "$harden" = false ]; then
  # Keywords are matched outside the "Out of scope" section: naming a later feature there
  # ("sign-in comes in F4") is not this feature touching it.
  scope="$(awk 'tolower($0) ~ /^#+[ \t]*out of scope/ {skip=1; next} /^#/ {skip=0} !skip' <<<"$brief")"
  while IFS= read -r k; do
    [ -n "$k" ] && grep -qiwF -- "$k" <<<"$scope" && { harden=true; why="keyword: $k"; break; }
  done < <(cfg '.harden.keywords[]? // empty')
fi
if [ "$harden" = true ] && [ "$tier" != high ]; then
  jq -nc --arg why "$why" '{error:"HARDEN needs TIER high: re-run as high tier", harden_why:$why}'; exit 1
fi
plan=""; build=""; review=""
if [ "$harden" = true ]; then
  list="harness/hardening/CHECKLIST.md"; extra="$(cfg '.harden.checklist_extra // empty')"
  [ -n "$extra" ] && list="$list and $extra"
  plan="HARDEN: this feature needs security hardening. Read $list. Add a Hardening section to the plan with one task per checklist item, each citing its ID (H1, ...) and with its own test; mark an item that does not apply as '- [x] (n/a: <reason>)'."
  build="HARDEN: this feature needs security hardening. The Hardening tasks in plan.md come from $list; do them with their tests like any other task. Tests written for those tasks are final once committed: later rounds may not edit them."
  review="HARDEN: check every item in $list against the diff and the plan's Hardening section. An item that applies and is not done with a real test is an important finding. Any test file in fix-test-edits.txt means the verdict fails on a HARDEN feature regardless of your ruling."
fi
jq -nc --arg f "$feat" --argjson i "$issue" --arg t "$tier" --argjson h "$harden" --arg why "$why" \
  --arg hp "$plan" --arg hb "$build" --arg hr "$review" \
  --arg app "$(cfg .app_dir)" --arg spec "$(cfg .spec_dir)" --arg base "$BASE_BRANCH" \
  '{feature:$f,issue:$i,tier:$t,harden:$h,harden_why:$why,harden_plan:$hp,harden_build:$hb,harden_review:$hr,app_dir:$app,spec_dir:$spec,base:$base}'
