#!/usr/bin/env bash
# Forge adapter. Uses gh when it is logged in; otherwise writes a request file that the
# orchestrator carries out with its own GitHub access, and exits 3.
# Ops: pr-create <head> <base> <title> <body-file> | issue-create <title> <body> [label] | merge <pr>
source "$(dirname "$0")/lib.sh"
op="${1:?op}"; shift
if gh auth status >/dev/null 2>&1; then
  case "$op" in
    pr-create) gh pr create --head "$1" --base "$2" --title "$3" --body-file "$4" ;;
    issue-create) gh issue create --title "$1" --body "$2" ${3:+--label "$3"} --label "$(cfg .label)" ;;
    merge) gh pr merge "$1" --merge ;;
    *) echo "unknown op $op" >&2; exit 2 ;;
  esac
  exit $?
fi
d="$CLAUDEX_ROOT/state/forge"; mkdir -p "$d"; f="$d/$(date -u +%Y%m%dT%H%M%S)-$op.json"
jq -n --arg op "$op" --args '{op:$op,args:$ARGS.positional,label:"'"$(cfg .label)"'"}' -- "$@" > "$f"
echo "{\"request\":\"$f\"}"; exit 3
