#!/usr/bin/env bash
# Forge adapter. Uses gh when it is logged in; otherwise writes a request file that the
# orchestrator carries out with its own GitHub access, and exits 3.
# Ops: pr-create <head> <base> <title> <body-file> [extra-label] | issue-create <title> <body> [label] | merge <pr>
# A PR labelled "harden" is merged only by the owner: merge refuses it (exit 4), and a merge
# request file says so. The hard block is branch protection on the base branch; see CONTRACTS.md.
source "$(dirname "$0")/lib.sh"
op="${1:?op}"; shift
if gh auth status >/dev/null 2>&1; then
  case "$op" in
    pr-create)
      # Create the label if it's missing; an existing label keeps its colour and description.
      [ -n "${5:-}" ] && { gh label create "$5" --color B60205 --description "Security hardening: owner merges" >/dev/null 2>&1 || true; }
      gh pr create --head "$1" --base "$2" --title "$3" --body-file "$4" ${5:+--label "$5"} ;;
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
jq -n --arg op "$op" --arg label "$(cfg .label)" --arg note "$note" --args \
  '{op:$op,args:$ARGS.positional,label:$label} + (if $note != "" then {note:$note} else {} end)' -- "$@" > "$f"
echo "{\"request\":\"$f\"}"; exit 3
