#!/usr/bin/env bash
# One branch and one worktree per feature.
# Usage: feature.sh start <id> [from-branch]   prints the worktree path
#        feature.sh path <id>
# start refuses (exit 5) to stack on a feature in pr-draft unless the owner labelled its PR
# owner:accept (forge.sh owner-decision), and sends a nudge saying what it waits for. A new
# worktree only: an existing one is reused as before.
source "$(dirname "$0")/lib.sh"
cmd="${1:?cmd}"; id="${2:?id}"; top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)"
br="$(cfg .branch_prefix)$(tr '[:upper:]' '[:lower:]' <<<"$id")"; wt="$top/../.claudex-wt/$id"
case "$cmd" in
  start)
    from="${3:-origin/$BASE_BRANCH}"; git -C "$top" fetch -q origin "$BASE_BRANCH" || true
    if [ ! -d "$wt" ]; then
      fb="${from#origin/}"; dep=""
      for s in "$CLAUDEX_ROOT"/state/*.json; do
        [ -f "$s" ] && [ "$(jq -r '.branch // empty' "$s" 2>/dev/null)" = "$fb" ] && { dep="$s"; break; }
      done
      if [ -n "$dep" ] && [ "$(jq -r .state "$dep")" = pr-draft ]; then
        df="$(jq -r .feature "$dep")"
        dec="$("$HARNESS_DIR/scripts/forge.sh" owner-decision "$fb" 2>/dev/null | jq -r '.decision // empty' 2>/dev/null)"
        if [ "$dec" != accept ]; then
          why="$id builds on $df, whose PR is a draft waiting for you (decision: ${dec:-unreadable}). Label it owner:accept to unblock or owner:rework to send it back."
          "$HARNESS_DIR/scripts/nudge.sh" "$fb" "claudex: $id blocked by $df" "$why" >/dev/null
          echo "refused: $why" >&2; exit 5
        fi
      fi
      if git -C "$top" rev-parse -q --verify "$br" >/dev/null; then git -C "$top" worktree add -q "$wt" "$br"
      else git -C "$top" worktree add -q -b "$br" "$wt" "$from"; fi
    fi
    echo "$(cd "$wt" && pwd)/$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)" ;;
  path) echo "$(cd "$wt" && pwd)/$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)" ;;
  *) echo "usage: feature.sh start|path <id> [from]" >&2; exit 2 ;;
esac
