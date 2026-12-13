#!/usr/bin/env bash
# Apply a rating (risk.sh output) to a feature (CONTRACTS.md, "Risk rating").
# Usage: risk-apply.sh <feature> <risk.json> <stage> [base-ref]   stage: initial | specify | plan | gap | paths
#   base-ref is passed to risk-trigger.sh for stage paths (default origin/<base_branch>).
#   - Writes risk.json and a short risk.md into the feature's spec folder (state/<feature>.risk.json if it has none yet).
#   - Records {stage, tier, harden, severity, rule_fired, data_classes, at, disagreement?, rated_paths} as .risk in state/<feature>.json.
#   - HARDEN is only ever turned on (.harden=true), never off; only the owner lowers it, as a decision row.
#   - Mid-build: if the feature's state is a build state and this rating turns HARDEN on for the first time, the
#     checkpoint state becomes `escalated` (code on the branch stays; re-run design as TIER high HARDEN, then tests
#     first, then build). A `rerate-needed` state that does not escalate goes back to `built`.
#   Prints {"action":"none"|"raised"|"escalated","harden","tier","stage"}.
source "$(dirname "$0")/lib.sh"
feat="${1:?feature}"; rj="${2:?risk.json}"; stage="${3:?stage}"; base="${4:-}"
case "$stage" in initial|specify|plan|gap|paths) ;; *) echo "risk-apply: unknown stage $stage" >&2; exit 2 ;; esac
die() { echo "risk-apply: $*" >&2; exit 1; }
jq -e '(.harden|type)=="boolean" and (.tier=="high" or .tier=="normal") and (.severity|type)=="string"' "$rj" >/dev/null 2>&1 || die "not a risk.sh result: $rj"
s="$CLAUDEX_ROOT/state"; mkdir -p "$s"; sf="$s/$feat.json"; [ -e "$sf" ] || echo '{}' > "$sf"
old="$(jq -c . "$sf")" || die "state/$feat.json is not valid JSON"
prev_h="$(jq -r '.harden // false' <<<"$old")"; prev_state="$(jq -r '.state // ""' <<<"$old")"
sd="$("$(dirname "$0")/spec.sh" get "$feat" 2>/dev/null)" || sd=""
if [ -n "$sd" ] && [ -d "$CLAUDEX_ROOT/$sd" ]; then dest="$CLAUDEX_ROOT/$sd/risk.json"; md="$CLAUDEX_ROOT/$sd/risk.md"; else dest="$s/$feat.risk.json"; md="$s/$feat.risk.md"; fi
cp "$rj" "$dest" || die "can't write $dest"
{ echo "## Risk rating ($stage)"; echo
  jq -r '"- Severity \(.severity): likelihood \(.likelihood) (\(.likelihood_level)), impact \(.impact) (\(.impact_level)).",
         "- Outcome: TIER \(.tier)\(if .harden then ", HARDEN" else "" end).",
         (.rule_fired[]? | "- Rule: " + .),
         (if .held_by_prior then "- Held by the earlier rating: a re-rating can only raise the outcome." else empty end),
         (if .disagreement then "- **Disagreement:** " + .disagreement else empty end)' "$rj"; } > "$md"
paths="[]"; [ "$stage" = paths ] && paths="$("$(dirname "$0")/risk-trigger.sh" paths "$feat" ${base:+"$base"} | jq -c '.paths')"
new="$(jq --slurpfile r "$rj" --arg st "$stage" --argjson paths "$paths" '
  . + {risk: ({stage:$st, tier:$r[0].tier, harden:$r[0].harden, severity:$r[0].severity, rule_fired:$r[0].rule_fired, data_classes:($r[0].data_classes // []), at:(now|todate)}
        + (if $r[0].disagreement then {disagreement:$r[0].disagreement} else {} end)
        + {rated_paths: (((.risk.rated_paths // []) + $paths) | unique)})}
  + (if $r[0].harden then {harden:true} else {} end)' <<<"$old")" || die "could not update the state"
printf '%s\n' "$new" > "$sf.tmp" && mv "$sf.tmp" "$sf" || die "can't write $sf"
now_h="$(jq -r '.harden // false' "$sf")"; action=none
[ "$now_h" = true ] && [ "$prev_h" != true ] && action=raised
case "$prev_state" in built|incomplete|gap|rerate-needed|effort-failed) mid=1 ;; *) mid=0 ;; esac
if [ "$action" = raised ] && [ "$mid" = 1 ]; then
  action=escalated
  "$(dirname "$0")/checkpoint.sh" "$feat" escalated "re-run claudex-design-high from the threat model as TIER high HARDEN, then tests first, then claudex-build-high" >/dev/null || die "checkpoint failed"
elif [ "$prev_state" = rerate-needed ]; then
  "$(dirname "$0")/checkpoint.sh" "$feat" built "run claudex-ship-$(jq -r .tier "$rj")" >/dev/null || die "checkpoint failed"
fi
jq -nc --arg a "$action" --arg t "$(jq -r .tier "$rj")" --arg s "$stage" --argjson h "$now_h" '{action:$a,harden:$h,tier:$t,stage:$s}'
