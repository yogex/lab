#!/usr/bin/env bash
# Usage: gaps.sh unsettled <spec-dir>   prints gap files in <spec-dir>/gaps not yet settled, oldest first
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = unsettled ] || { echo "usage: gaps.sh unsettled <spec-dir>" >&2; exit 2; }
d="${2:?spec dir}"; spec="$(basename "$d")"; log="$CLAUDEX_ROOT/state/gaps.jsonl"
for f in $(ls "$d/gaps"/G*.json 2>/dev/null | sort -V); do
  id="$(basename "$f" .json)"
  if [ -f "$log" ] && [ -n "$(jq -c --arg s "$spec" --arg id "$id" 'select(.spec==$s and .id==$id)' "$log")" ]; then continue; fi
  echo "$f"
done
