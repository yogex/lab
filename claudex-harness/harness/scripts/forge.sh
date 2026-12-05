#!/usr/bin/env bash
# Forge adapter. Uses gh when it is logged in; otherwise writes a request file that the
# orchestrator carries out with its own GitHub access, and exits 3.
# Ops: pr-create <head> <base> <title> <body-file> [extra-label] [draft] | issue-create <title> <body> [label]
#      merge <pr> [head-sha]: with a SHA, GitHub merges only if the PR head is still that commit
#      pr-merged <pr> [head-sha] [base]: prints {"merged","merge_sha","merged_by","base","head_sha","ok"}; exit 0
#        only when merged and, when given, the merged head is <head-sha> and the base is <base>; 1 otherwise
#      pr-label <pr-or-branch> add|remove <label>
#      owner-decision <pr-or-branch>: prints {"decision": "accept"|"rework"|"none", "ignored": [...]}.
#        Only owner:accept / owner:rework labels that GitHub's event log shows the owner (config
#        `owner`) added count. Both present: rework. Exits 4 if it can't read them (fail closed).
# A PR labelled "harden" or with the tests-first label is merged only by the owner: merge refuses it (exit 4), and a merge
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
    pr-merged)
      j="$(gh pr view "$1" --json mergedAt,mergeCommit,mergedBy,baseRefName,headRefOid)" || { echo "forge: can't read PR $1" >&2; exit 1; }
      r="$(jq -c --arg h "${2:-}" --arg b "${3:-}" '{merged:(.mergedAt != null), merge_sha:(.mergeCommit.oid // ""),
        merged_by:(.mergedBy.login // ""), base:.baseRefName, head_sha:(.headRefOid // "")}
        | .ok = (.merged and ($h == "" or .head_sha == $h) and ($b == "" or .base == $b))' <<<"$j")" || exit 1
      echo "$r"; jq -e .ok >/dev/null <<<"$r" ;;
    issue-create) gh issue create --title "$1" --body "$2" ${3:+--label "$3"} --label "$(cfg .label)" ;;
    merge)
      # Fail closed: if the labels can't be read, don't merge.
      labels="$(gh pr view "$1" --json labels -q '.labels[].name')" \
        || { echo "refused: could not read labels on PR $1; not merging" >&2; exit 4; }
      for l in harden "$(cfg '.harden.tests_first.label // "tests-first"')"; do
        if grep -qxF -- "$l" <<<"$labels"; then echo "refused: PR $1 is labelled $l; only the owner merges it" >&2; exit 4; fi
      done
      gh pr merge "$1" --merge ${2:+--match-head-commit "$2"} ;;
    pr-label)
      [ "$2" = add ] && { gh label create "$3" --color FBCA04 --description "Waiting for an owner decision" >/dev/null 2>&1 || true; }
      gh pr edit "$1" "--$2-label" "$3" >/dev/null ;;
    owner-decision)
      own="$(cfg '.owner // empty')"; [ -n "$own" ] || { echo "refused: config has no owner" >&2; exit 4; }
      n="$(gh pr view "$1" --json number -q .number)" && [ -n "$n" ] || { echo "refused: no PR for $1" >&2; exit 4; }
      labels="$(gh pr view "$n" --json labels -q '.labels[].name')" || { echo "refused: could not read labels on PR $n" >&2; exit 4; }
      ev="$(gh api "repos/{owner}/{repo}/issues/$n/events" --paginate \
        -q '.[] | select(.event == "labeled") | [.label.name, .actor.login] | @tsv')" || { echo "refused: could not read label events on PR $n" >&2; exit 4; }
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
