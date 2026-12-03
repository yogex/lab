#!/usr/bin/env bash
# Settle or park one gap file (harness/DESIGN.md, section 7).
# Usage: gap.sh <gap.json> <rating Low|Medium|High> <decision-text> <log-id>
#   Low/Medium (small): writes one line to <spec>/decisions.md, prints {"action":"resume"}.
#   High or big: writes decisions/PENDING.md entry (and a gap-issue request for big), prints {"action":"park"}.
source "$(dirname "$0")/lib.sh"
g="${1:?gap file}"; rating="${2:?rating}"; decision="${3:-}"; logid="${4:-D?}"
jq -e '.question and (.options|length>=2 and length<=3) and .recommendation and .risk_if_wrong and (.size=="small" or .size=="big")' "$g" >/dev/null \
  || { echo '{"action":"invalid","why":"gap file does not match the contract"}'; exit 1; }
gid="$(basename "$g" .json)"; size="$(jq -r .size "$g")"; spec="$(cd "$(dirname "$g")/.." && pwd)"
state="$CLAUDEX_ROOT/state"; mkdir -p "$state"
jq -nc --arg spec "$(basename "$spec")" --arg id "$gid" --arg size "$size" --arg rating "$rating" '{spec:$spec,id:$id,size:$size,rating:$rating,at:(now|todate)}' >> "$state/gaps.jsonl"
if [ "$rating" != High ] && [ "$size" = small ]; then
  [ -f "$spec/decisions.md" ] || printf '# Decisions during build\n\nOne line each. This file wins where it conflicts with spec.md.\n\n' > "$spec/decisions.md"
  echo "- $decision ($logid, $gid)" >> "$spec/decisions.md"
  echo '{"action":"resume"}'
else
  mkdir -p "$CLAUDEX_ROOT/decisions"; p="$CLAUDEX_ROOT/decisions/PENDING.md"
  [ -f "$p" ] || printf '# Pending decisions (owner)\n\n' > "$p"
  { echo "## $gid ($(basename "$spec"), $rating, $size)"; echo; jq -r '"**Question:** \(.question)\n\n" + ([.options[] | "- **\(.id)**: \(.summary). Trade-off: \(.tradeoff)"] | join("\n")) + "\n\n**Recommendation:** \(.recommendation). **Risk if wrong:** \(.risk_if_wrong)\n"' "$g"; } >> "$p"
  if [ "$size" = big ]; then
    "$(dirname "$0")/forge.sh" issue-create "Gap $gid in $(basename "$spec")" "$(jq -r .question "$g")" gap >/dev/null || true
  fi
  echo '{"action":"park"}'
fi
