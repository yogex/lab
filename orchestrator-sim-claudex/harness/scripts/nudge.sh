#!/usr/bin/env bash
# One-way phone notice through ntfy (https://ntfy.sh). Any orchestrator can run it: it is a
# shell command, not an agent feature. It carries no decision: decisions are owner labels on
# the PR (see CONTRACTS.md, "Owner decision"), so a forged or lost notice can't unblock work.
# Usage: nudge.sh <title> <message> [click-url]
#   CLAUDEX_NTFY_TOPIC   topic to post to; keep it secret (anyone with it can read the notices).
#                        Unset: nothing is sent.
#   CLAUDEX_NTFY_SERVER  default https://ntfy.sh
# Never fails the run: always exits 0 and prints {"sent": bool, ...}.
title="${1:-claudex}"; msg="${2:-}"; url="${3:-}"
topic="${CLAUDEX_NTFY_TOPIC:-}"; server="${CLAUDEX_NTFY_SERVER:-https://ntfy.sh}"
out() { jq -nc --argjson s "$1" --arg r "$2" '{sent:$s} + (if $r != "" then {reason:$r} else {} end)'; }
[ -n "$topic" ] || { out false "CLAUDEX_NTFY_TOPIC not set"; exit 0; }
code="$(curl -sS -m 10 -o /dev/null -w '%{http_code}' -H "Title: $title" -H "Tags: claudex" \
  ${url:+-H "Click: $url"} --data-binary "$msg" "$server/$topic" 2>/dev/null)" || code="000"
case "$code" in 2*) out true "" ;; *) out false "ntfy returned $code" ;; esac
exit 0
