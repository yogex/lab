#!/usr/bin/env bash
# One-way notice to the owner. Any orchestrator can run it: it is a shell command, not an
# agent feature. It carries no decision: decisions are owner labels on the PR (see
# CONTRACTS.md, "Owner decision"), so a lost or forged notice can't unblock work.
# Usage: nudge.sh <pr-or-branch> <title> <message>
#   CLAUDEX_NUDGE  github (default): a PR comment that @mentions the config owner, so it
#                  arrives through GitHub Mobile. GitHub doesn't notify you of your own
#                  activity, so this only reaches the owner when gh is logged in as another
#                  identity (a bot or app account).
#                  ntfy: post to CLAUDEX_NTFY_TOPIC on CLAUDEX_NTFY_SERVER (default
#                  https://ntfy.sh); needs the ntfy app.  none: send nothing.
# The same title is sent once per PR (github mode checks earlier comments), so retries don't
# spam. Never fails the run: always exits 0 and prints {"sent": bool, "via", "reason"?}.
source "$(dirname "$0")/lib.sh" 2>/dev/null || true
ref="${1:-}"; title="${2:-claudex}"; msg="${3:-}"; via="${CLAUDEX_NUDGE:-github}"
out() { jq -nc --argjson s "$1" --arg v "$via" --arg r "$2" '{sent:$s, via:$v} + (if $r != "" then {reason:$r} else {} end)'; exit 0; }
case "$via" in
  none) out false "CLAUDEX_NUDGE=none" ;;
  ntfy)
    topic="${CLAUDEX_NTFY_TOPIC:-}"; server="${CLAUDEX_NTFY_SERVER:-https://ntfy.sh}"
    [ -n "$topic" ] || out false "CLAUDEX_NTFY_TOPIC not set"
    url="$(gh pr view "$ref" --json url -q .url 2>/dev/null || true)"
    code="$(curl -sS -m 10 -o /dev/null -w '%{http_code}' -H "Title: $title" -H "Tags: claudex" \
      ${url:+-H "Click: $url"} --data-binary "$msg" "$server/$topic" 2>/dev/null)" || code="000"
    case "$code" in 2*) out true "" ;; *) out false "ntfy returned $code" ;; esac ;;
  github)
    own="$(cfg '.owner // empty' 2>/dev/null)"; [ -n "$own" ] || out false "config has no owner"
    gh auth status >/dev/null 2>&1 || out false "gh not logged in"
    mark="<!-- claudex-nudge: $title -->"
    seen="$(gh pr view "$ref" --json comments -q '.comments[].body' 2>/dev/null)" || out false "no PR for $ref"
    grep -qF -- "$mark" <<<"$seen" && out false "already sent"
    me="$(gh api user -q .login 2>/dev/null || true)"
    gh pr comment "$ref" --body "$(printf '%s\n@%s **%s**\n\n%s' "$mark" "$own" "$title" "$msg")" >/dev/null 2>&1 \
      || out false "could not comment on $ref"
    [ "$me" = "$own" ] && out true "posted, but gh is logged in as the owner, so GitHub won't notify you"
    out true "" ;;
  *) out false "unknown CLAUDEX_NUDGE=$via" ;;
esac
