#!/usr/bin/env bash
# Combine the keyword rule with a model rating. Never lowers a rating.
# Usage: rate.sh <model-rating Low|Medium|High|uncertain> <text-file>
source "$(dirname "$0")/lib.sh"
model="${1:?rating}"; file="${2:?text file}"
rank() { case "$1" in Low) echo 1;; Medium) echo 2;; High) echo 3;; *) echo 0;; esac; }
name() { case "$1" in 1) echo Low;; 2) echo Medium;; *) echo High;; esac; }
r=$(rank "$model")
[ "$model" = uncertain ] && r=2          # uncertain: one level above Low
[ "$r" = 0 ] && r=3                      # unknown answer: treat as High
[ "$("$(dirname "$0")/impact.sh" < "$file")" = High ] && r=3
name "$r"
