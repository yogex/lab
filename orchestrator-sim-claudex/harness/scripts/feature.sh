#!/usr/bin/env bash
# One branch and one worktree per feature.
# Usage: feature.sh start <id> [from-branch]   prints the worktree path
#        feature.sh path <id>
source "$(dirname "$0")/lib.sh"
cmd="${1:?cmd}"; id="${2:?id}"; top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)"
br="$(cfg .branch_prefix)$(tr '[:upper:]' '[:lower:]' <<<"$id")"; wt="$top/../.claudex-wt/$id"
case "$cmd" in
  start)
    from="${3:-origin/$BASE_BRANCH}"; git -C "$top" fetch -q origin "$BASE_BRANCH" || true
    if [ ! -d "$wt" ]; then
      if git -C "$top" rev-parse -q --verify "$br" >/dev/null; then git -C "$top" worktree add -q "$wt" "$br"
      else git -C "$top" worktree add -q -b "$br" "$wt" "$from"; fi
    fi
    echo "$(cd "$wt" && pwd)/$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)" ;;
  path) echo "$(cd "$wt" && pwd)/$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)" ;;
  *) echo "usage: feature.sh start|path <id> [from]" >&2; exit 2 ;;
esac
