#!/usr/bin/env bash
# Project hook: print report totals in the CI log after the checks (issue #56 V5, access matrix).
f=todo-cal/test-results/access-matrix.json
if [ -f "$f" ]; then
  jq '{combinations,passed,failed,ownership_checks,ownership_failed,failures:[.failures[]|"\(.collection) \(.operation) \(.caller) \(.channel): expected \(.expected), got \(.actual)"]}' "$f"
else echo "no access-matrix report"; fi
