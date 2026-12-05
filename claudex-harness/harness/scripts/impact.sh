#!/usr/bin/env bash
# Keyword rule for impact ratings. Reads text on stdin.
# Prints "High" if any configured high-impact keyword appears, otherwise "none".
# A model rating (Haiku) may raise a rating; this rule can only force High.
source "$(dirname "$0")/lib.sh"
text="$(tr '[:upper:]' '[:lower:]')"
while IFS= read -r k; do
  [ -n "$k" ] && grep -qF -- "$k" <<<"$text" && { echo High; exit 0; }
done < <(cfg '.high_keywords[]')
echo none
