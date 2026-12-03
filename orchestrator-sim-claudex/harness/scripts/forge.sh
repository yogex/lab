#!/usr/bin/env bash
# Forge adapter. Uses gh when it is logged in; otherwise writes a request file that the
# orchestrator carries out with its own GitHub access, and exits 3.
# Ops: pr-create <head> <base> <title> <body-file> [extra-label] [draft] | issue-create <title> <body> [label] | merge <pr>
# A PR labelled "harden" is merged only by the owner: merge refuses it (exit 4), and a merge
# request file says so. The hard block is branch protection on the base branch; see CONTRACTS.md.
# Identity: when CLAUDEX_BOT_TOKEN is set, every gh call runs as the bot (GH_TOKEN). Without a bot,
# merge still refuses a harden PR. Every PR the engine opens carries guard.agent_label, so the
# protected-path guard knows it is agent work (guard.sh ci).
source "$(dirname "$0")/lib.sh"
op="${1:?op}"; shift
[ -n "${CLAUDEX_BOT_TOKEN:-}" ] && export GH_TOKEN="$CLAUDEX_BOT_TOKEN"
agent_label="$(cfg '.guard.agent_label // "bengine"')"
if gh auth status >/dev/null 2>&1; then
  case "$op" in
    pr-create)
      # Create the label if it's missing; an existing label keeps its colour and description.
      [ -n "${5:-}" ] && { gh label create "$5" --color B60205 --description "Security hardening: owner merges" >/dev/null 2>&1 || true; }
      gh label create "$agent_label" --color 5319E7 --description "Opened by the build engine (agent)" >/dev/null 2>&1 || true
      # A re-ship updates the branch's open PR (body, label, draft state) instead of a duplicate.
      cur="$(gh pr view "$1" --json number,isDraft -q '"\(.number) \(.isDraft)"' 2>/dev/null)" || cur=""
      if [ -n "$cur" ]; then
        n="${cur% *}"; isdraft="${cur#* }"
        gh pr edit "$n" --body-file "$4" --add-label "$agent_label" ${5:+--add-label "$5"} || exit 1
        if [ "${6:-}" = draft ] && [ "$isdraft" != true ]; then gh pr ready "$n" --undo || exit 1
        elif [ "${6:-}" != draft ] && [ "$isdraft" = true ]; then gh pr ready "$n" || exit 1; fi
        echo "updated PR $n"
      else
        gh pr create --head "$1" --base "$2" --title "$3" --body-file "$4" --label "$agent_label" ${5:+--label "$5"} ${6:+--draft}
      fi ;;
    issue-create) gh issue create --title "$1" --body "$2" ${3:+--label "$3"} --label "$(cfg .label)" ;;
    merge)
      # Fail closed: if the labels can't be read, don't merge.
      labels="$(gh pr view "$1" --json labels -q '.labels[].name')" \
        || { echo "refused: could not read labels on PR $1; not merging" >&2; exit 4; }
      if grep -qx harden <<<"$labels"; then
        echo "refused: PR $1 is labelled harden; only the owner merges it" >&2; exit 4
      fi
      gh pr merge "$1" --merge ;;
    *) echo "unknown op $op" >&2; exit 2 ;;
  esac
  exit $?
fi
d="$CLAUDEX_ROOT/state/forge"; mkdir -p "$d"; f="$d/$(date -u +%Y%m%dT%H%M%S)-$op.json"
note=""; [ "$op" = merge ] && note="If this PR is labelled harden, do not merge it: only the owner merges a harden PR."
jq -n --arg op "$op" --arg label "$(cfg .label)" --arg note "$note" --arg al "$agent_label" --args \
  '{op:$op,args:$ARGS.positional,label:$label} + (if $op == "pr-create" then {agent_label:$al} else {} end)
   + (if $note != "" then {note:$note} else {} end)' -- "$@" > "$f"
echo "{\"request\":\"$f\"}"; exit 3
