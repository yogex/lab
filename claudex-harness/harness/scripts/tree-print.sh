#!/usr/bin/env bash
# Fingerprint of HEAD and the working tree: "<head sha> <16 hex of the status digest>".
# The ship workflow saves it before the 2b judge; verify-gate.sh compares it after.
source "$(dirname "$0")/lib.sh"
echo "$(git rev-parse HEAD 2>/dev/null) $(git status --porcelain 2>/dev/null | sha256 | cut -c1-16)"
