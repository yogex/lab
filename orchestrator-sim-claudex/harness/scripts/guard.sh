#!/usr/bin/env bash
# Protected-path guard. Fails when an AGENT change touches a protected path.
#   guard.sh local [base-ref]            agent = CLAUDEX_AGENT=1 (set by the engine's workflows).
#                                        Compares base-ref...HEAD plus uncommitted and untracked files.
#                                        base-ref defaults to origin/<base_branch>.
#   guard.sh ci <pr> <base-sha> <head-sha>
#                                        agent = the PR has, or ever had, the agent label, or its author
#                                        is an agent login. Reads GitHub with `gh api` (GH_TOKEN, GITHUB_REPOSITORY).
# Config (claudex.json): guard.agent_label, guard.agent_logins[], guard.protected[],
#   harden.tests_first.{label,paths[]} (HARDEN tests-first, see CONTRACTS.md):
#   - a PR labelled tests_first.label passes only if every file it changes matches tests_first.paths
#     (those paths are protected, so the owner's Code Owner review and merge still apply);
#   - an agent change may carry a protected file that matches tests_first.paths only if the file is
#     byte-identical to its copy in an owner-merged tests-first commit that is in its history.
#     ci: the tests-first PRs merged into the PR's head branch, read from GitHub, merged by the owner or
#     a harden.tests_first.approvers[] login that is not an agent login.
#     local: tests_first.merge_sha in state/*.json, written by tests-first.sh gate after it checked
#     GitHub. (Local is a convenience; CI is the authority.)
#   A protected pattern is relative to the folder holding harness/, or to the repo root when it starts
#   with "/". "*" and "**" both match across folders. Env CLAUDEX_AGENT_LOGIN adds one more agent login.
# Exit: 0 pass, 1 an agent change touches a protected path (or GitHub can't be read: fail closed), 2 usage.
source "$(dirname "$0")/lib.sh"
mode="${1:-}"; shift || true
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || { echo "guard: not a git repo" >&2; exit 2; }
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"   # e.g. "sub/" or ""
label="$(cfg '.guard.agent_label // "bengine"')"
rootrel() { while IFS= read -r p; do case "$p" in /*) echo "${p#/}" ;; *) echo "$prefix$p" ;; esac; done; }
mapfile -t pats < <(cfg '.guard.protected[]? // empty' | rootrel)
tf_label="$(cfg '.harden.tests_first.label // "tests-first"')"
mapfile -t tpats < <(cfg '.harden.tests_first.paths[]? // empty' | rootrel)
[ "${#pats[@]}" -gt 0 ] || { echo "guard: no protected paths configured"; exit 0; }

matching() { # $1 = name of a pattern array; reads paths on stdin, prints those matching a pattern
  local -n ps="$1"; local f p
  while IFS= read -r f; do [ -n "$f" ] || continue
    for p in "${ps[@]}"; do
      # shellcheck disable=SC2053  # pattern match on purpose
      if [[ "$f" == $p ]]; then echo "$f"; break; fi
    done
  done | sort -u
}
protected_hits() { matching pats; }
# Reads protected hits on stdin. Prints "allow <f>" for a test file byte-identical to its copy in an
# owner-merged tests-first commit ($tf_shas) that is in $1's history, and "hit <f>" for the rest.
classify_hits() {
  local head="$1" f s ok a b
  while IFS= read -r f; do [ -n "$f" ] || continue; ok=""
    if [ -n "$(matching tpats <<<"$f")" ]; then
      for s in $tf_shas; do
        git -C "$top" merge-base --is-ancestor "$s" "$head" 2>/dev/null || continue
        a="$(git -C "$top" rev-parse -q --verify "$s:$f" 2>/dev/null)"; b="$(git -C "$top" rev-parse -q --verify "$head:$f" 2>/dev/null)"
        [ -n "$a" ] && [ "$a" = "$b" ] && { ok=1; break; }
      done
    fi
    if [ -n "$ok" ]; then echo "allow $f"; else echo "hit $f"; fi
  done
}
allowed=(); tf_shas=""

case "$mode" in
  local)
    if [ "${CLAUDEX_AGENT:-}" != 1 ]; then echo "guard: not an agent change (CLAUDEX_AGENT unset); nothing to check"; exit 0; fi
    base="${1:-origin/$BASE_BRANCH}"
    git -C "$top" rev-parse -q --verify "$base^{commit}" >/dev/null || { echo "guard: base $base not found; failing closed"; exit 1; }
    files="$(cd "$top" && { git diff --name-only "$base...HEAD"; git diff --name-only HEAD; git ls-files --others --exclude-standard; })" \
      || { echo "guard: git diff failed; failing closed"; exit 1; }
    why="CLAUDEX_AGENT=1"; head=HEAD
    tf_shas="$(cat "$CLAUDEX_ROOT"/state/*.json 2>/dev/null | jq -r '.tests_first.merge_sha? // empty' 2>/dev/null)"
    dirty="$(cd "$top" && { git diff --name-only HEAD; git ls-files --others --exclude-standard; })" ;;
  ci)
    pr="${1:?pr}"; bsha="${2:?base sha}"; hsha="${3:?head sha}"; repo="${GITHUB_REPOSITORY:-}"
    [ -n "$repo" ] || repo="$(git -C "$top" remote get-url origin | sed -E 's#(\.git)?$##; s#.*[:/]([^/]+/[^/]+)$#\1#')"
    issue="$(gh api "repos/$repo/pulls/$pr")" || { echo "guard: can't read PR $pr; failing closed"; exit 1; }
    events='[]'; page=1
    while :; do
      e="$(gh api "repos/$repo/issues/$pr/events?per_page=100&page=$page")" || { echo "guard: can't read PR $pr events; failing closed"; exit 1; }
      [ "$(jq 'length' <<<"$e")" -gt 0 ] || break
      events="$(jq -s 'add' <(echo "$events") <(echo "$e"))"; page=$((page+1)); [ "$page" -le 50 ] || break
    done
    author="$(jq -r '.user.login // ""' <<<"$issue")"
    logins="$( { cfg '.guard.agent_logins[]? // empty'; [ -n "${CLAUDEX_AGENT_LOGIN:-}" ] && echo "$CLAUDEX_AGENT_LOGIN"; } | grep -v '^$' || true)"
    why=""
    if jq -e --arg l "$label" '[.labels[]?.name] | index($l)' >/dev/null <<<"$issue"; then why="label $label"
    elif jq -e --arg l "$label" 'map(select(.event=="labeled" and .label.name==$l)) | length > 0' >/dev/null <<<"$events"; then why="label $label (added earlier, since removed)"
    elif [ -n "$author" ] && grep -qxF -- "$author" <<<"$logins"; then why="author $author"; fi
    files="$(cd "$top" && git diff --name-only "$bsha...$hsha")" || { echo "guard: git diff failed; failing closed"; exit 1; }
    head="$hsha"; dirty=""
    if [ "${#tpats[@]}" -gt 0 ] && jq -e --arg l "$tf_label" '[.labels[]?.name] | index($l)' >/dev/null <<<"$issue"; then
      other="$(grep -vxF -f <(matching tpats <<<"$files") <<<"$files" | grep -v '^$' || true)"
      if [ -n "$other" ]; then
        echo "guard: FAIL: tests-first PR $pr (label $tf_label) changes files outside the tests-first paths:"; sed 's/^/  /' <<<"$other"
        echo "Tests-first paths: ${tpats[*]}"; exit 1
      fi
      echo "guard: pass: tests-first PR $pr changes only tests-first paths; Code Owner review and the owner's merge apply"; exit 0
    fi
    if [ -z "$why" ]; then echo "guard: PR $pr is not an agent PR (no '$label' label ever, author $author); nothing to check"; exit 0; fi
    if [ "${#tpats[@]}" -gt 0 ]; then
      href="$(jq -r '.head.ref // ""' <<<"$issue")"
      if [ -n "$href" ]; then
        approvers="$(tf_approvers)"   # empty: no tests-first merge counts
        tf="$(gh api "repos/$repo/pulls?state=closed&base=$href&per_page=100")" || { echo "guard: can't read tests-first PRs; failing closed"; exit 1; }
        for n in $(jq -r --arg l "$tf_label" '.[] | select(.merged_at != null) | select([.labels[]?.name] | index($l)) | .number' <<<"$tf"); do
          m="$(gh api "repos/$repo/pulls/$n")" || { echo "guard: can't read PR $n; failing closed"; exit 1; }
          by="$(jq -r '.merged_by.login // ""' <<<"$m")"
          if [ -z "$by" ] || grep -qxF -- "$by" <<<"$logins" || ! grep -qxF -- "$by" <<<"$approvers"; then
            echo "guard: note: tests-first PR $n was merged by '${by:-unknown}', not the owner or a tests-first approver; not counted"; continue; fi
          tf_shas="$tf_shas $(jq -r '.merge_commit_sha // empty' <<<"$m")"
        done
      fi
    fi ;;
  *) echo "usage: guard.sh local [base-ref] | ci <pr> <base-sha> <head-sha>" >&2; exit 2 ;;
esac

hits="$(protected_hits <<<"$files")"
# Owner-merged tests-first files are allowed when unchanged; a working-tree edit to one still counts.
if [ -n "$hits" ] && [ -n "${tf_shas// /}" ]; then
  edited="$(matching pats <<<"$dirty")"
  cls="$(grep -vxF -f <(printf '%s' "$edited") <<<"$hits" | classify_hits "$head")"
  mapfile -t allowed < <(sed -n 's/^allow //p' <<<"$cls")
  hits="$( { sed -n 's/^hit //p' <<<"$cls"; printf '%s\n' "$edited"; } | grep -v '^$' | sort -u)"
  [ "${#allowed[@]}" -gt 0 ] && echo "guard: allowed, identical to an owner-merged tests-first commit: ${allowed[*]}"
fi
if [ -n "$hits" ]; then
  echo "guard: FAIL: agent change ($why) touches protected paths:"
  sed 's/^/  /' <<<"$hits"
  echo "Protected patterns: ${pats[*]}"
  echo "Only the owner changes these. Agent work on them goes through an owner-reviewed PR without the '$label' label."
  exit 1
fi
echo "guard: pass: agent change ($why) touches no protected path"
