#!/usr/bin/env bash
# Fail if harness/ mentions the product. Usage: product-grep.sh <word>...
cd "$(dirname "$0")/.." || exit 2
hits=$(grep -rniwE "$(IFS='|'; echo "$*")" --exclude-dir=vendor --exclude-dir=fixture --exclude=product-grep.sh . || true)
[ -z "$hits" ] && { echo "harness/: no product names"; exit 0; }
echo "$hits"; exit 1
