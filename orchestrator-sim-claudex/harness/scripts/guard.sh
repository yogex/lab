#!/usr/bin/env bash
# Protected-path guard. Fails when an AGENT change touches a protected path.
#   guard.sh local [base-ref]            agent = CLAUDEX_AGENT=1 (set by the engine's workflows).
#                                        Compares base-ref...HEAD plus uncommitted and untracked files.
#                                        base-ref defaults to origin/<base_branch>.
#   guard.sh ci <pr> <base-sha> <head-sha>
#                                        agent = the PR has, or ever had, the agent label, or its author
#                                        is an agent login. Reads GitHub with `gh api` (GH_TOKEN, GITHUB_REPOSITORY).
# Config (claudex.json): guard.agent_label, guard.agent_logins[], guard.protected[].
#   A protected pattern is relative to the folder holding harness/, or to the repo root when it starts
#   with "/". "*" and "**" both match across folders. Env CLAUDEX_AGENT_LOGIN adds one more agent login.
# Exit: 0 pass, 1 an agent change touches a protected path (or GitHub can't be read: fail closed), 2 usage.
source "$(dirname "$0")/lib.sh"
mode="${1:-}"; shift || true
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || { echo "guard: not a git repo" >&2; exit 2; }
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"   # e.g. "sub/" or ""
label="$(cfg '.guard.agent_label // "bengine"')"
mapfile -t pats < <(cfg '.guard.protected[]? // empty' | while IFS= read -r p; do
  case "$p" in /*) echo "${p#/}" ;; *) echo "$prefix$p" ;; esac; done)
[ "${#pats[@]}" -gt 0 ] || { echo "guard: no protected paths configured"; exit 0; }

protected_hits() { # reads repo-root-relative paths on stdin, prints the protected ones
  local f p
  while IFS= read -r f; do [ -n "$f" ] || continue
    for p in "${pats[@]}"; do
      # shellcheck disable=SC2053  # pattern match on purpose
      if [[ "$f" == $p ]]; then echo "$f"; break; fi
    done
  done | sort -u
}

case "$mode" in
  local)
    if [ "${CLAUDEX_AGENT:-}" != 1 ]; then echo "guard: not an agent change (CLAUDEX_AGENT unset); nothing to check"; exit 0; fi
    base="${1:-origin/$BASE_BRANCH}"
    git -C "$top" rev-parse -q --verify "$base^{commit}" >/dev/null || { echo "guard: base $base not found; failing closed"; exit 1; }
    files="$(cd "$top" && { git diff --name-only "$base...HEAD"; git diff --name-only HEAD; git ls-files --others --exclude-standard; })" \
      || { echo "guard: git diff failed; failing closed"; exit 1; }
    why="CLAUDEX_AGENT=1" ;;
  ci)
    pr="${1:?pr}"; bsha="${2:?base sha}"; hsha="${3:?head sha}"; repo="${GITHUB_REPOSITORY:-}"
    [ -n "$repo" ] || repo="$(git -C "$top" remote get-url origin | sed -E 's#(\.git)?$##; s#.*[:/]([^/]+/[^/]+)$#\1#')"
    issue="$(gh api "repos/$repo/issues/$pr")" || { echo "guard: can't read PR $pr; failing closed"; exit 1; }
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
    if [ -z "$why" ]; then echo "guard: PR $pr is not an agent PR (no '$label' label ever, author $author); nothing to check"; exit 0; fi
    files="$(cd "$top" && git diff --name-only "$bsha...$hsha")" || { echo "guard: git diff failed; failing closed"; exit 1; } ;;
  *) echo "usage: guard.sh local [base-ref] | ci <pr> <base-sha> <head-sha>" >&2; exit 2 ;;
esac

hits="$(protected_hits <<<"$files")"
if [ -n "$hits" ]; then
  echo "guard: FAIL: agent change ($why) touches protected paths:"
  sed 's/^/  /' <<<"$hits"
  echo "Protected patterns: ${pats[*]}"
  echo "Only the owner changes these. Agent work on them goes through an owner-reviewed PR without the '$label' label."
  exit 1
fi
echo "guard: pass: agent change ($why) touches no protected path"
