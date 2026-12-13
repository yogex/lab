# Crypto, one-time-code and secrets checklist

Used when a HARDEN feature's rating (`state/<feature>.json` `.risk.data_classes`) lists `credential`, `otp`, `encryption` or `secret` (`harden.class_checklists` changes which classes load which file). It is read with `harness/hardening/CHECKLIST.md`. The planner adds one task per item that applies, each with its own test; an item that does not apply is marked n/a with a reason.

| ID | Item | What "done" looks like |
|---|---|---|
| C1 | No custom crypto | Only Node `crypto` or WebCrypto, or a library listed in the project's crypto libraries file (`harden.crypto_deps.libs`, owner-approved) |
| C2 | Known-answer tests | One-time codes: the RFC 4226 Appendix D (HOTP) and RFC 6238 Appendix B (TOTP) test vectors pass. Encryption and hashing: the library's published vectors or NIST vectors |
| C3 | Constant-time comparison | Codes, tokens and MACs are compared with `crypto.timingSafeEqual` or the library's equivalent |
| C4 | One-time-code rules | An attempt limit per account and per IP; each code works once; at most one time step either side accepted; replay rejected; codes and seeds never logged |
| C5 | Encryption | Authenticated encryption (AES-256-GCM or XChaCha20-Poly1305); a unique nonce per message; the key comes from the environment or a key service, never the database; a key id is stored with each ciphertext so keys can rotate |
| C6 | Password hashing | The framework's built-in PBKDF2, or argon2id. Any other scheme needs an owner decision |
| C7 | Secrets at rest | One-time-code seeds and API keys are encrypted at rest and never returned by any API or GraphQL field |
| C8 | Recovery codes | Stored hashed; each works once |

## Property tests (for features that encrypt)

- Encrypting then decrypting returns the input, for any string.
- Changing any byte of a ciphertext makes decryption fail.
- Nonces are unique across 10,000 encryptions.

## Red-team cases (added to the threat model for these features)

- Brute force within the attempt limit.
- Code replay, and reuse after a successful sign-in.
- Timing differences on comparison, using many samples and reporting medians.
- Nonce reuse: encrypt the same text twice and compare.
- A tampered ciphertext being accepted.

## Library choice

Choosing a crypto, one-time-code or hashing library is a High decision. The engine parks it for the owner and never makes it. Evidence to give the owner: latest release date, maintainers, open security advisories and weekly downloads. The check `crypto-deps.sh` fails a PR that adds such a dependency that is not in the libraries file.

## Outside review

A feature that encrypts stored data or stores one-time-code seeds needs an outside review before merge. The required check `crypto-review` fails until the owner adds the label `crypto-reviewed` (after the review) or `crypto-review-deferred` (a recorded decision to defer; the scope goes in a PR comment). The engine never adds either label.
