#!/usr/bin/env bash
# Fails when a change adds a dependency with a crypto, one-time-code or hashing purpose that the owner has not approved.
# Usage: crypto-deps.sh check <base-ref> [head-ref]    (head-ref defaults to HEAD)
# Config harden.crypto_deps: .libs (path of the approved list, default project/crypto-libs.json: {"allowed":[names]}),
#   .package_files[] (default: package.json and <app_dir>/package.json), .patterns[] (extra regexes, matched case-insensitively
#   against the dependency name, on top of the built-in ones: crypto, otp, hash, sodium, nacl, jose, jwt, bcrypt, argon, scrypt,
#   pbkdf, cipher, aes, md5, sha<digits>, forge, speakeasy, keccak, ed25519, secp256k1).
# Only added names count; a dependency already on the base is not rechecked. Exit 0 clean, 1 violations (listed), 2 usage.
source "$(dirname "$0")/lib.sh"
[ "${1:-}" = check ] || { echo "usage: crypto-deps.sh check <base-ref> [head-ref]" >&2; exit 2; }
base="${2:?base-ref}"; head="${3:-HEAD}"
top="$(git -C "$CLAUDEX_ROOT" rev-parse --show-toplevel)" || exit 2; prefix="$(git -C "$CLAUDEX_ROOT" rev-parse --show-prefix)"
libs="$CLAUDEX_ROOT/$(cfg '.harden.crypto_deps.libs // "project/crypto-libs.json"')"
allowed='[]'; [ -f "$libs" ] && { allowed="$(jq -c '.allowed // []' "$libs" 2>/dev/null)" || { echo "crypto-deps: can't read $libs" >&2; exit 1; }; }
mapfile -t files < <(cfg '.harden.crypto_deps.package_files[]? // empty'); [ "${#files[@]}" -gt 0 ] || files=(package.json "$(cfg .app_dir)/package.json")
pat='crypto|otp|hash|sodium|nacl|jose|jwt|bcrypt|argon|scrypt|pbkdf|cipher|aes|md5|sha[0-9]|forge|speakeasy|keccak|ed25519|secp256k1'
while IFS= read -r x; do [ -n "$x" ] && pat="$pat|$x"; done < <(cfg '.harden.crypto_deps.patterns[]? // empty')
bad=0
for f in "${files[@]}"; do
  p="$prefix$f"
  names() { git -C "$top" show "$1:$p" 2>/dev/null | jq -r '[(.dependencies // {}), (.devDependencies // {}), (.optionalDependencies // {})] | add | keys[]' 2>/dev/null | sort -u; }
  added="$(comm -13 <(names "$base") <(names "$head"))"
  while IFS= read -r n; do [ -n "$n" ] || continue
    if grep -qiE "$pat" <<<"$n" && ! jq -e --arg n "$n" 'index($n) != null' >/dev/null <<<"$allowed"; then
      echo "crypto-deps: $f adds \"$n\", a crypto, one-time-code or hashing package that is not in $(cfg '.harden.crypto_deps.libs // "project/crypto-libs.json"'). The owner chooses crypto libraries."; bad=1; fi
  done <<<"$added"
done
[ "$bad" = 0 ] && echo "crypto-deps: no unapproved crypto dependency added"; exit "$bad"
