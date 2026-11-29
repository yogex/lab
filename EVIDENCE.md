# Codex evidence ledger

| Claim | Evidence |
| --- | --- |
| GitHub and standalone Codex initially failed authentication and later recovered. | [Redacted log](evidence/redacted-run-log.txt), [preflight issue](https://github.com/yogex/lab/issues/3) |
| The disposable Actions workflow started. | [Actions run](https://github.com/yogex/lab/actions/runs/46220253069) |
| The production scratch app built after an ESM fix, then failed its SQLite collection read. | [Preflight findings](PREFLIGHT.md), [NO-GO update](https://github.com/yogex/lab/issues/3#issuecomment-7255791297) |
| Spec Kit, the fresh Codex session, and Archon preflight probes passed. The approval was simulated for an echo-only probe. | [Redacted log](evidence/redacted-run-log.txt) |
| Applying migrations before production startup is the proposed recovery. The Codex run stopped before features, eval, and independent verification. | [Preflight findings](PREFLIGHT.md) |
