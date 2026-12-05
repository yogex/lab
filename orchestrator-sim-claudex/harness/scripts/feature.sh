#!/usr/bin/env bash
# One branch and one worktree per feature.
# Usage: feature.sh start <id> [from-branch]   prints the worktree path
#        feature.sh path <id>
#        feature.sh root                       prints this project's worktree folder
# Worktrees live in <main checkout>/../.claudex-wt/<repo>-<key>/<id>, where <key> hashes the repository's
# Git common directory and the project's path in it, so two products (or two projects in one repo) that
# both have an F1 never share a worktree. An existing worktree is reused only if it belongs to this
# repository and is on the feature's branch; otherwise start fails (exit 6).
# start refuses (exit 5) to stack on a feature in pr-draft unless the owner labelled its PR
# owner:accept (forge.sh owner-decision), and sends a nudge saying what it waits for. The start point is
# resolved to one commit; the dependency's checkpoint is read from that commit and the new branch is
# created at it, so the decision and the code are the same version. A feature branch's state/ is not
# visible from the main checkout, so the caller's state/ is used only when that commit has no checkpoint.
source "$(dirname "$0")/lib.sh"
cmd="${1:?cmd}"; id="${2:-}"
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || exit 1
prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"
common="$(cd "$top" && cd "$(git rev-parse --git-common-dir)" && pwd -P)" || { echo "feature: can't find the Git common directory" >&2; exit 1; }
main="$(dirname "$common")"; [ "$(basename "$common")" = .git ] || main="$common"   # bare repo: next to it
key="$(basename "$main")-$(printf '%s|%s' "$common" "$prefix" | sha256 | cut -c1-10)"
wtroot="$main/../.claudex-wt/$key"
if [ "$cmd" = root ]; then mkdir -p "$wtroot" && (cd "$wtroot" && pwd); exit; fi
[ -n "$id" ] || { echo "usage: feature.sh start|path <id> [from] | root" >&2; exit 2; }
br="$(cfg .branch_prefix)$(tr '[:upper:]' '[:lower:]' <<<"$id")"; wt="$wtroot/$id"

# state/<feature>.json, on commit <ref>, whose branch is <fb>: prints its JSON, or nothing.
state_on() {
  local ref="$1" fb="$2" p
  while IFS= read -r p; do
    git -C "$top" show "$ref:$p" 2>/dev/null | jq -c --arg b "$fb" 'select(.branch == $b)' 2>/dev/null
  done < <(git -C "$top" ls-tree --name-only "$ref" -- "${prefix}state/" 2>/dev/null | grep '\.json$')
}

case "$cmd" in
  start)
    from="${3:-origin/$BASE_BRANCH}"; git -C "$top" fetch -q origin "$BASE_BRANCH" 2>/dev/null || true
    if [ -d "$wt" ]; then
      wc="$(cd "$wt" && cd "$(git rev-parse --git-common-dir 2>/dev/null)" 2>/dev/null && pwd -P)"
      wb="$(git -C "$wt" rev-parse --abbrev-ref HEAD 2>/dev/null)"
      [ "$wc" = "$common" ] && [ "$wb" = "$br" ] || {
        echo "feature: $wt exists but is not $br in this repository (repo: ${wc:-none}, branch: ${wb:-none}); not reusing it" >&2; exit 6; }
    else
      fb="${from#origin/}"; dep=""
      git -C "$top" fetch -q origin "$fb" 2>/dev/null || true
      at="$(git -C "$top" rev-parse -q --verify "$from^{commit}")" \
        || { echo "feature: can't resolve start point $from" >&2; exit 1; }
      dep="$(state_on "$at" "$fb" | head -1)"
      if [ -z "$dep" ]; then   # no checkpoint for that branch at that commit: fall back to this checkout's state/
        for s in "$CLAUDEX_ROOT"/state/*.json; do
          [ -f "$s" ] && dep="$(jq -c --arg b "$fb" 'select(.branch == $b)' "$s" 2>/dev/null)" && [ -n "$dep" ] && break
        done
      fi
      if [ -n "$dep" ] && [ "$(jq -r .state <<<"$dep")" = pr-draft ]; then
        df="$(jq -r .feature <<<"$dep")"
        dec="$("$HARNESS_DIR/scripts/forge.sh" owner-decision "$fb" 2>/dev/null | jq -r '.decision // empty' 2>/dev/null)"
        if [ "$dec" != accept ]; then
          why="$id builds on $df, whose PR is a draft waiting for you (decision: ${dec:-unreadable}). Label it owner:accept to unblock or owner:rework to send it back."
          "$HARNESS_DIR/scripts/nudge.sh" "$fb" "claudex: $id blocked by $df" "$why" >/dev/null
          echo "refused: $why" >&2; exit 5
        fi
      fi
      mkdir -p "$wtroot"
      if git -C "$top" rev-parse -q --verify "refs/heads/$br" >/dev/null; then git -C "$top" worktree add -q "$wt" "$br"
      else git -C "$top" worktree add -q -b "$br" "$wt" "$at"; fi \
        || { echo "feature: git worktree add failed for $br at $wt" >&2; exit 1; }
    fi
    echo "$(cd "$wt" && pwd)/$prefix" ;;
  path) [ -d "$wt" ] || { echo "feature: no worktree for $id at $wt" >&2; exit 1; }; echo "$(cd "$wt" && pwd)/$prefix" ;;
  *) echo "usage: feature.sh start|path <id> [from] | root" >&2; exit 2 ;;
esac
