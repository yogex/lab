#!/usr/bin/env bash
# HARDEN tests first (see CONTRACTS.md). Abuse-case tests are written before the build, merged by
# the owner into the feature branch, and the build refuses to start until that merge is in the branch.
# Config: harden.tests_first.label (default "tests-first"), .paths[] (guard pattern rules: relative to
# the folder holding harness/, a leading "/" means the repo root), .branch_suffix (default "-tests").
# Usage (from the feature checkout):
#   tests-first.sh check            exit 1, listing them, if a changed or new file is outside the paths
#   tests-first.sh open <feature>   commit the test files on <branch><suffix>, push both branches, open a
#                                   PR into the feature branch with the tests-first label; record it in
#                                   state/<feature>.json (tests_first: {branch, base, pr})
#   tests-first.sh gate <feature>   for a HARDEN feature: exit 1 (refused) unless the recorded PR is merged,
#                                   by someone who is not an agent login, and its merge commit is in HEAD
#                                   (after a fast-forward from origin). Records tests_first.merge_sha.
source "$(dirname "$0")/lib.sh"
cmd="${1:-}"; feat="${2:-}"
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || exit 2
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"
label="$(cfg '.harden.tests_first.label // "tests-first"')"; suffix="$(cfg '.harden.tests_first.branch_suffix // "-tests"')"
mapfile -t tpats < <(cfg '.harden.tests_first.paths[]? // empty' | while IFS= read -r p; do case "$p" in /*) echo "${p#/}" ;; *) echo "$prefix$p" ;; esac; done)
state="$CLAUDEX_ROOT/state/$feat.json"
setstate() { # jq args (options, then the filter) applied to the state file
  mkdir -p "$(dirname "$state")"; [ -e "$state" ] || echo '{}' > "$state"
  jq "$@" "$state" > "$state.tmp" && mv "$state.tmp" "$state" || { echo "tests-first: can't write $state" >&2; exit 1; }; }
changed() { (cd "$top" && { git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sort -u | grep -v '^$'); }
outside() { local f p m; while IFS= read -r f; do m=""
    # $p is a glob on purpose.
    # shellcheck disable=SC2053
    for p in "${tpats[@]}"; do [[ "$f" == $p ]] && { m=1; break; }; done
    [ -n "$m" ] || echo "$f"; done; }
[ "${#tpats[@]}" -gt 0 ] || { echo "tests-first: no harden.tests_first.paths configured" >&2; exit 2; }
case "$cmd" in
  check)
    bad="$(changed | grep -v "^${prefix}state/" | outside)"
    if [ -n "$bad" ]; then echo "tests-first: files outside the tests-first paths (${tpats[*]}):"; sed 's/^/  /' <<<"$bad"; exit 1; fi
    n="$(changed | grep -vc "^${prefix}state/" || true)"; [ "$n" -gt 0 ] || { echo "tests-first: no test files written"; exit 1; }
    echo "tests-first: $n test file(s), all inside the tests-first paths" ;;
  open)
    [ -n "$feat" ] || { echo "usage: tests-first.sh open <feature>" >&2; exit 2; }
    "$0" check || exit 1
    base="$(git -C "$top" rev-parse --abbrev-ref HEAD)"; br="$base$suffix"
    files="$(changed | grep -v "^${prefix}state/")"
    git -C "$top" push -q -u origin "$base" || { echo "tests-first: can't push $base" >&2; exit 1; }
    git -C "$top" checkout -q -B "$br" || exit 1
    (cd "$top" && { mapfile -t fl <<<"$files"; git add -- "${fl[@]}"; } && git commit -q -m "tests first: $feat abuse-case tests (HARDEN)") || exit 1
    git -C "$top" push -q -u origin "$br" || { echo "tests-first: can't push $br" >&2; git -C "$top" checkout -q "$base"; exit 1; }
    git -C "$top" checkout -q "$base" || exit 1
    body="$(mktemp)"; printf '%s\n' "HARDEN tests first for $feat: abuse-case tests from the threat model, written before the build." \
      "" "The owner reviews and merges this PR into \`$base\`. The build refuses to start until this merge is in that branch," \
      "and the guard lets the build PR carry these files only unchanged." "" "Files:" "$(sed 's/^/- `/; s/$/`/' <<<"$files")" > "$body"
    out="$("$HARNESS_DIR/scripts/forge.sh" pr-create "$br" "$base" "$feat: tests first (HARDEN)" "$body" "$label")"; rc=$?
    pr="$(grep -oE '/pull/[0-9]+' <<<"$out" | tail -1 | tr -dc 0-9)"
    [ "$rc" = 3 ] && pr="request:$(jq -r .request <<<"$out")"
    setstate --arg b "$br" --arg base "$base" --arg pr "$pr" '. + {tests_first:{branch:$b,base:$base,pr:$pr}}'
    jq -nc --arg b "$br" --arg base "$base" --arg pr "$pr" '{branch:$b,base:$base,pr:$pr}'
    [ "$rc" = 0 ] || [ "$rc" = 3 ] ;;
  gate)
    [ -n "$feat" ] || { echo "usage: tests-first.sh gate <feature>" >&2; exit 2; }
    [ "$(jq -r '.harden // false' "$state" 2>/dev/null)" = true ] || { echo '{"required":false}'; exit 0; }
    refuse() { echo "refused: HARDEN feature $feat: $1. The owner merges its tests-first PR into the feature branch before the build starts." >&2
      jq -nc --arg r "$1" '{required:true,ok:false,reason:$r}'; exit 1; }
    pr="$(jq -r '.tests_first.pr // ""' "$state")"
    [[ "$pr" =~ ^[0-9]+$ ]] || refuse "no tests-first PR recorded (state tests_first.pr = '${pr}')"
    m="$("$HARNESS_DIR/scripts/forge.sh" pr-merged "$pr")" || refuse "tests-first PR #$pr is not merged"
    sha="$(jq -r .merge_sha <<<"$m")"; by="$(jq -r .merged_by <<<"$m")"
    logins="$( { cfg '.guard.agent_logins[]? // empty'; echo "${CLAUDEX_AGENT_LOGIN:-}"; } | grep -v '^$' || true)"
    approvers="$(tf_approvers)"
    [ -n "$approvers" ] || refuse "the config names no owner or harden.tests_first.approvers, so no merge can count"
    { [ -n "$by" ] && grep -qxF -- "$by" <<<"$approvers" && ! grep -qxF -- "$by" <<<"$logins"; } \
      || refuse "tests-first PR #$pr was merged by '$by', who is not the owner or a tests-first approver"
    want="$(jq -r '.tests_first.base // ""' "$state")"; got="$(jq -r '.base // ""' <<<"$m")"
    [ -n "$want" ] && [ "$got" = "$want" ] || refuse "tests-first PR #$pr was merged into '$got', not the feature branch '$want'"
    br="$(git -C "$top" rev-parse --abbrev-ref HEAD)"
    git -C "$top" fetch -q origin "$br" 2>/dev/null && git -C "$top" merge -q --ff-only "origin/$br" 2>/dev/null
    git -C "$top" merge-base --is-ancestor "$sha" HEAD 2>/dev/null || refuse "the merge of tests-first PR #$pr ($sha) is not in $br"
    setstate --arg s "$sha" --arg by "$by" '.tests_first += {merge_sha:$s,merged_by:$by}'
    jq -nc --arg pr "$pr" --arg s "$sha" --arg by "$by" '{required:true,ok:true,pr:$pr,merge_sha:$s,merged_by:$by}' ;;
  *) echo "usage: tests-first.sh check | open <feature> | gate <feature>" >&2; exit 2 ;;
esac
