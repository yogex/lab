#!/usr/bin/env bash
# Parse a brief (stdin). First line: FEATURE <id> ISSUE #<n> TIER <normal|high>.
# Prints {"feature","issue","tier","app_dir","spec_dir","base"} with paths from the config.
source "$(dirname "$0")/lib.sh"
first="$(head -1)"
[[ "$first" =~ ^FEATURE\ ([^ ]+)\ ISSUE\ \#([0-9]+)\ TIER\ (normal|high) ]] || { echo '{"error":"bad brief first line"}'; exit 1; }
jq -nc --arg f "${BASH_REMATCH[1]}" --argjson i "${BASH_REMATCH[2]}" --arg t "${BASH_REMATCH[3]}" \
  --arg app "$(cfg .app_dir)" --arg spec "$(cfg .spec_dir)" --arg base "$BASE_BRANCH" \
  '{feature:$f,issue:$i,tier:$t,app_dir:$app,spec_dir:$spec,base:$base}'
