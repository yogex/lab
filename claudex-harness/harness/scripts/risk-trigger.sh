#!/usr/bin/env bash
# Re-rating triggers (CONTRACTS.md, "Risk rating").
# Usage: risk-trigger.sh paths <feature> [base-ref]
#   Files changed on the branch (base-ref...HEAD plus uncommitted and untracked; base-ref defaults to
#   origin/<base_branch>) that match risk.sensitive_paths[] (patterns relative to the folder holding harness/,
#   or to the repo root with a leading "/"; "*" and "**" match across folders). A path already rated for this
#   feature (state/<feature>.json .risk.rated_paths) is not triggered again.
#   Prints {"triggered","paths":[...],"unrated":[...]}. Exit 0.
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = paths ] || { echo "usage: risk-trigger.sh paths <feature> [base-ref]" >&2; exit 2; }
feat="${2:?feature}"; ref="${3:-origin/$BASE_BRANCH}"
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || { echo '{"triggered":false,"error":"not a git repo"}'; exit 1; }
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"
mapfile -t pats < <(cfg '.risk.sensitive_paths[]? // empty' | while IFS= read -r p; do case "$p" in /*) echo "${p#/}" ;; *) echo "$prefix$p" ;; esac; done)
changed="$( (cd "$top" && { git diff --name-only "$ref...HEAD" 2>/dev/null || true; git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sort -u | grep -v '^$') )"
hit=()
while IFS= read -r f; do [ -n "$f" ] || continue
  for p in "${pats[@]}"; do
    # $p is a glob on purpose.
    # shellcheck disable=SC2053
    [[ "$f" == $p ]] && { hit+=("$f"); break; }
  done
done <<<"$changed"
rated="$(jq -c '.risk.rated_paths // []' "$CLAUDEX_ROOT/state/$feat.json" 2>/dev/null || echo '[]')"
jq -nc --argjson hit "$(printf '%s\n' "${hit[@]+"${hit[@]}"}" | jq -R . | jq -sc 'map(select(. != ""))')" --argjson rated "$rated" \
  '{triggered: (($hit - $rated)|length > 0), paths: $hit, unrated: ($hit - $rated)}'
