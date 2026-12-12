#!/usr/bin/env bash
# Forge adapter. Uses GitHub's REST API through `gh api` when it can read the repo; otherwise writes a
# request file that the orchestrator carries out with its own GitHub access, and exits 3.
# REST only, because some environments (cloud sessions behind a proxy) refuse GitHub's GraphQL API,
# which `gh pr ...` and `gh issue ...` use. One exception: REST can't turn an existing PR into a draft
# or back, so a re-ship that changes the draft state uses `gh pr ready` and fails (exit 1) where
# GraphQL is refused. A new PR is opened as a draft through REST.
# Ops: available: exit 0 if the repo can be read through gh, 1 otherwise
#      pr-create <head> <base> <title> <body-file> [extra-label] [draft] | issue-create <title> <body> [label]
#      merge <pr> [head-sha]: with a SHA, GitHub merges only if the PR head is still that commit
#      pr-merged <pr> [head-sha] [base]: prints {"merged","merge_sha","merged_by","base","head_sha","ok"}; exit 0
#        only when merged and, when given, the merged head is <head-sha> and the base is <base>; 1 otherwise
#      pr-label <pr-or-branch> add|remove <label>
#      owner-decision <pr-or-branch>: prints {"decision": "accept"|"rework"|"none", "ignored": [...]}.
#        Only owner:accept / owner:rework labels that GitHub's event log shows the owner (config
#        `owner`) added count. Both present: rework. Exits 4 if it can't read them (fail closed).
# <pr> may also be a branch: its open PR, or else its newest PR.
# A PR labelled "harden" or with the tests-first label is merged only by the owner: merge refuses it (exit 4), and a merge
# request file says so. The hard block is branch protection on the base branch; see CONTRACTS.md.
# Identity: when CLAUDEX_BOT_TOKEN is set, every gh call runs as the bot (GH_TOKEN). Without a bot,
# merge still refuses a harden PR. Every PR the engine opens carries guard.agent_label, so the
# protected-path guard knows it is agent work (guard.sh ci).
source "$(dirname "$0")/lib.sh"
op="${1:?op}"; shift
[ -n "${CLAUDEX_BOT_TOKEN:-}" ] && export GH_TOKEN="$CLAUDEX_BOT_TOKEN"
agent_label="$(cfg '.guard.agent_label // "bengine"')"
full="$(gh api 'repos/{owner}/{repo}' --jq .full_name 2>/dev/null)" || full=""
[ "$op" = available ] && { [ -n "$full" ]; exit $?; }

# REST helpers. Lists are read a page at a time (100 per page) until a page comes back empty.
api() { gh api "$@"; }
pages() { # endpoint (with ?query) and jq filter -> the filter's output over every page
  local p=1 r s='?'; [[ "$1" == *\?* ]] && s='&'
  while :; do r="$(api "$1${s}per_page=100&page=$p" 2>/dev/null)" || return 1
    [ "$(jq 'length' <<<"$r")" -gt 0 ] || return 0; jq -r "$2" <<<"$r" || return 1; p=$((p+1)); [ "$p" -le 50 ] || return 0; done; }
pr_of() { # pr number or branch -> PR number (open first, then newest of any state)
  if [[ "$1" =~ ^[0-9]+$ ]]; then echo "$1"; return 0; fi
  local n s; for s in open all; do
    n="$(api "repos/$full/pulls?state=$s&head=${full%%/*}:$1&per_page=1" --jq '.[0].number // empty' 2>/dev/null)" || return 1
    [ -n "$n" ] && { echo "$n"; return 0; }
  done; return 1; }
labels_of() { api "repos/$full/issues/$1/labels?per_page=100" --jq '.[].name'; }
label_make() { api "repos/$full/labels" -f name="$1" -f color="$2" -f description="$3" >/dev/null 2>&1 || true; }
label_add() { local n="$1"; shift; local a=(); for l in "$@"; do a+=(-f "labels[]=$l"); done; api "repos/$full/issues/$n/labels" "${a[@]}" >/dev/null; }

if [ -n "$full" ]; then
  case "$op" in
    pr-create)
      # Create the label if it's missing; an existing label keeps its colour and description.
      [ -n "${5:-}" ] && label_make "$5" B60205 "Security hardening: owner merges"
      label_make "$agent_label" 5319E7 "Opened by the build engine (agent)"
      # A re-ship updates the branch's open PR (body, label, draft state) instead of a duplicate.
      cur="$(api "repos/$full/pulls?state=open&head=${full%%/*}:$1&per_page=1" --jq '.[0] | select(. != null) | "\(.number) \(.draft)"')" || exit 1
      if [ -n "$cur" ]; then
        n="${cur% *}"; isdraft="${cur#* }"
        api -X PATCH "repos/$full/pulls/$n" -F "body=@$4" >/dev/null || exit 1
        label_add "$n" "$agent_label" ${5:+"$5"} || exit 1
        if [ "${6:-}" = draft ] && [ "$isdraft" != true ]; then gh pr ready "$n" --undo || { echo "forge: can't make PR $n a draft (needs GitHub's GraphQL API)" >&2; exit 1; }
        elif [ "${6:-}" != draft ] && [ "$isdraft" = true ]; then gh pr ready "$n" || { echo "forge: can't mark PR $n ready (needs GitHub's GraphQL API)" >&2; exit 1; }; fi
        echo "updated PR $n"
      else
        dr=false; [ "${6:-}" = draft ] && dr=true
        j="$(api "repos/$full/pulls" -f head="$1" -f base="$2" -f title="$3" -F "body=@$4" -F draft="$dr")" || exit 1
        n="$(jq -r .number <<<"$j")"; label_add "$n" "$agent_label" ${5:+"$5"} || exit 1
        jq -r .html_url <<<"$j"
      fi ;;
    pr-merged)
      n="$(pr_of "$1")" || { echo "forge: no PR for $1" >&2; exit 1; }
      j="$(api "repos/$full/pulls/$n")" || { echo "forge: can't read PR $1" >&2; exit 1; }
      r="$(jq -c --arg h "${2:-}" --arg b "${3:-}" '{merged:(.merged == true), merge_sha:(if .merged == true then .merge_commit_sha // "" else "" end),
        merged_by:(.merged_by.login // ""), base:.base.ref, head_sha:(.head.sha // "")}
        | .ok = (.merged and ($h == "" or .head_sha == $h) and ($b == "" or .base == $b))' <<<"$j")" || exit 1
      echo "$r"; jq -e .ok >/dev/null <<<"$r" ;;
    issue-create)
      a=(-f "title=$1" -f "body=$2" -f "labels[]=$(cfg .label)"); [ -n "${3:-}" ] && a+=(-f "labels[]=$3")
      api "repos/$full/issues" "${a[@]}" --jq .html_url ;;
    merge)
      # Fail closed: if the PR or its labels can't be read, don't merge.
      n="$(pr_of "$1")" || { echo "refused: no PR for $1; not merging" >&2; exit 4; }
      labels="$(labels_of "$n")" || { echo "refused: could not read labels on PR $1; not merging" >&2; exit 4; }
      for l in harden "$(cfg '.harden.tests_first.label // "tests-first"')"; do
        if grep -qxF -- "$l" <<<"$labels"; then echo "refused: PR $1 is labelled $l; only the owner merges it" >&2; exit 4; fi
      done
      api -X PUT "repos/$full/pulls/$n/merge" -f merge_method=merge ${2:+-f "sha=$2"} --jq .message ;;
    pr-label)
      n="$(pr_of "$1")" || { echo "forge: no PR for $1" >&2; exit 1; }
      if [ "$2" = add ]; then label_make "$3" FBCA04 "Waiting for an owner decision"; label_add "$n" "$3"
      else api -X DELETE "repos/$full/issues/$n/labels/$3" >/dev/null; fi ;;
    owner-decision)
      own="$(cfg '.owner // empty')"; [ -n "$own" ] || { echo "refused: config has no owner" >&2; exit 4; }
      n="$(pr_of "$1")" && [ -n "$n" ] || { echo "refused: no PR for $1" >&2; exit 4; }
      labels="$(labels_of "$n")" || { echo "refused: could not read labels on PR $n" >&2; exit 4; }
      ev="$(pages "repos/$full/issues/$n/events" '.[] | select(.event == "labeled") | [.label.name, .actor.login] | @tsv')" \
        || { echo "refused: could not read label events on PR $n" >&2; exit 4; }
      valid=(); ignored=()
      for l in owner:accept owner:rework; do
        grep -qx "$l" <<<"$labels" || continue
        by="$(awk -F'\t' -v l="$l" '$1 == l { a = $2 } END { print a }' <<<"$ev")"  # who added it last
        if [ "$by" = "$own" ]; then valid+=("$l"); else ignored+=("$l added by ${by:-unknown}"); fi
      done
      d=none; for v in "${valid[@]}"; do [ "$v" = owner:rework ] && d=rework; [ "$v" = owner:accept ] && [ "$d" = none ] && d=accept; done
      jq -nc --arg d "$d" --arg pr "$n" '{decision:$d, pr:($pr|tonumber), ignored:$ARGS.positional}' --args -- "${ignored[@]}" ;;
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
