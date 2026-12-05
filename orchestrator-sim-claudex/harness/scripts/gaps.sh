#!/usr/bin/env bash
# Usage: gaps.sh unsettled <spec-dir>   prints gap files in <spec-dir>/gaps not yet settled, oldest first
#        gaps.sh show <gap-file>         prints the gap as one JSON line (question, options, recommendation,
#                                        risk_if_wrong, size) if it matches CONTRACTS.md; exits 1 otherwise
source "$(dirname "$0")/lib.sh"
if [ "${1:-}" = show ]; then
  g="${2:?gap file}"
  jq -ce '{question, options: [.options[] | {id, summary, tradeoff}], recommendation, risk_if_wrong, size}
    | select((.question|type) == "string" and (.question|length) > 0
      and (.options|length) >= 2 and (.options|length) <= 3
      and all(.options[]; (.summary|type) == "string")
      and (.recommendation|type) == "string" and (.risk_if_wrong|type) == "string"
      and (.size == "small" or .size == "big"))' "$g" 2>/dev/null \
    || { echo "gaps: $g does not match the gap file contract (CONTRACTS.md)" >&2; exit 1; }
  exit 0
fi
[ "${1:-}" = unsettled ] || { echo "usage: gaps.sh unsettled <spec-dir> | show <gap-file>" >&2; exit 2; }
d="${2:?spec dir}"; spec="$(basename "$d")"; log="$CLAUDEX_ROOT/state/gaps.jsonl"
# Oldest first: G2 before G10 (numeric, not text, order).
for f in $(for g in "$d/gaps"/G*.json; do [ -e "$g" ] && n="${g##*/G}" && echo "${n%.json} $g"; done | sort -n | cut -d' ' -f2-); do
  id="$(basename "$f" .json)"
  if [ -f "$log" ] && [ -n "$(jq -c --arg s "$spec" --arg id "$id" 'select(.spec==$s and .id==$id)' "$log")" ]; then continue; fi
  echo "$f"
done
