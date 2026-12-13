# Harness contracts (version 1)

These file formats are the harness's interface. A project hook or replacement script may change how a file is produced, not its shape.

## Config: `claudex.json`

| Field | Meaning |
|---|---|
| `version` | Contract version, `1` |
| `project` | Project name, for messages only |
| `owner` | The owner's GitHub login. Only owner labels this login added count (see Owner decision) |
| `base_branch`, `branch_prefix`, `label` | Integration branch, prefix for feature branches, GitHub label |
| `app_dir`, `spec_dir` | Paths relative to the folder holding `harness/`. Spec Kit creates one folder per feature under `spec_dir` |
| `checks[]` | `{name, run}` in order; each `run` executes in `app_dir` |
| `e2e_repeat` | `{glob, times, run, self_repeats}`: changed e2e specs re-run to catch flakes |
| `hooks.pre_checks` | Script run in `app_dir` before the checks (secrets, browsers), or `null` |
| `secrets[]` | Names of env vars the hook generates; masked in CI and scanned for in logs |
| `lockfiles[]` | Left out of the review diff |
| `high_keywords[]` | Any match forces an impact rating of High |
| `harden.keywords[]` | Whole-word matches in a brief are an alarm only: `brief.sh` lists them as `keyword_hits`, and a match with a rating that is not HARDEN is recorded as a disagreement. HTML comments, and the first paragraph and list items of an "Out of scope" section, are not matched |
| `harden.threat_model.actors[]`, `harden.threat_model.entry_points[]` | Who attacks and which ways in the project has. The HARDEN threat model must name each one; an entry point the app lacks is listed as "not present". Empty lists require nothing |
| `harden.tests_first.label`, `.paths[]`, `.branch_suffix`, `.approvers[]` | HARDEN tests first: the PR label (default `tests-first`), where abuse-case tests live (guard pattern rules), the tests branch suffix (default `-tests`), and GitHub logins besides `owner` whose merge of a tests-first PR counts (default none). Put the paths in `guard.protected` too, so agent changes to them need the owner |
| `harden.redteam.url`, `.start`, `.wait_s`, `.accounts`, `.timeout_s`, `.scanner_logs[]` | HARDEN red team: where the production build answers (default `http://127.0.0.1:3000`), the command that serves it, how long to wait for it (default 60 s), a command printing `KEY=VALUE` lines for two seeded accounts, the per-probe timeout (default 60 s), and globs (from the folder holding `harness/`) of scanner logs for the security review. See Adversarial review |
| `harden.mutation.run`, `.report`, `.paths[]`, `.floor` | HARDEN mutation gate: the command that runs the mutation tool, where its JSON report lands, the globs of the access and validation modules to score, and the floor (a number, or `null` to record only). Absent `run` means not enforced. See Deterministic verdict |
| `harden.scanner_checks[]` | Names of the checks the HARDEN evidence pack lists as scanners (default: names containing semgrep, gitleaks, audit, secret, scan or guard) |
| `harden.class_checklists{}` | Maps a data class from the risk rating to a checklist file the plan, threat model and review must read. Unset: credential, otp, encryption and secret load `harness/hardening/crypto.md` |
| `harden.crypto_deps.libs`, `.package_files[]`, `.patterns[]` | The owner-approved crypto library list (default `project/crypto-libs.json`, `{"allowed":[names]}`), the package files `crypto-deps.sh` reads (default `package.json` and `<app_dir>/package.json`) and extra dependency-name patterns |
| `harden.crypto_review.classes[]` | Data classes that need an outside-review label before merge (default encryption, otp) |
| `risk.harden_if_any`, `risk.tier_high_if`, `risk.sensitive_paths[]` | The decision rule `risk.sh` applies, and the paths whose change triggers a re-rating. See Risk rating |
| `harden.checklist_extra` | Path to project-specific hardening items, read with `harness/hardening/CHECKLIST.md`, or `null` |
| `guard.agent_label` | Label the forge puts on every PR it opens (default `bengine`). A PR that has it, or ever had it, is agent work for `guard.sh ci` |
| `guard.agent_logins[]` | GitHub logins whose PRs are agent work (the bot). CI also reads the repo variable `CLAUDEX_AGENT_LOGIN` |
| `guard.protected[]` | Paths an agent change must not touch. Relative to the folder holding `harness/`; a leading `/` means the repo root. `*` and `**` match across folders |
| `test_config[]` | Test config files (paths from the project folder), such as the Playwright and Vitest configs and `package.json`. Changes to them after the build count as test edits |
| `fix_rounds` | Codex fix rounds per check failure. The review has one address round, fixed in `ship.yaml`; `render.sh` refuses a config that still sets `address_rounds` |
| `gap_thresholds` | When to ask the owner for clearer briefs |
| `ci.name`, `ci.files{ci,guard,dast}`, `ci.branches[]` | Rendered into the CI workflows by `ci-render.sh`: workflow name prefix (default `claudex-<project folder>`), file names under `.github/workflows/` (default `<name>.yml`, `<name>-guard.yml`, `<name>-dast.yml`), PR base branches (default `base_branch` and `<branch_prefix>**`) |
| `ci.own_jobs[]`, `ci.node_version`, `ci.env_file`, `ci.artifacts[]`, `ci.product_words[]` | Read by the checks workflow at run time: checks that get a job of their own, Node version (empty: none set up), the env file in `app_dir` holding generated secrets (default `.env`), report paths uploaded as the `reports` artifact, words that must not appear under `harness/` |
| `ci.dast.url`, `ci.dast.branch_prefix` | DAST workflow: where the started app answers (default `http://localhost:3000`); optional head-branch prefix that also triggers the scan besides the `harden` label |
| `models` | Model per step: `spec`, `plan`, `review` by tier; `triage`; `build.model`, `build.effort` by tier; `verify.model`, `verify.effort` (the 2b judge) |
| `verify` | `base_setup[]` (commands run in the base worktree's app folder before 2a), `runners[]` (`{glob, run}`: a one-test command per test path glob, with `{file}`, `{name}`, `{junit}`), `budget_minutes` (2a time per PR) |

## `checks.json`

`{"ok": bool, "checks": [{"check": str, "status": "pass"|"fail", "seconds": int}]}`. One `<check>.log` per check in the same folder.

`checks.sh` runs every check by default (the engine's local gate). Two environment variables split the checks across CI jobs so that each has its own status:
- `CLAUDEX_ONLY="a b"` runs only those config checks. It skips the hook, the e2e repeat, the guard and the secret scan, and fails if no name matches.
- `CLAUDEX_SKIP="a b"` skips those config checks and runs everything else.

## CI workflows: `ci-render.sh`

`harness/templates/ci.yml`, `guard.yml` and `dast.yml` are rendered into the repo's `.github/workflows/` by `ci-render.sh write` (missing files only; `--force` overwrites). `install.sh` runs it. `ci-render.sh check` exits 1 when a workflow differs from its rendering; the checks workflow's harness job runs it, so a hand edit fails CI.
- Checks (`ci.yml`): a plan job reads the config; one job per `ci.own_jobs` check (`CLAUDEX_ONLY`); the app job runs the rest (`CLAUDEX_SKIP`), scans its output for generated secrets, runs `project/hooks/ci-report.sh` and uploads `ci.artifacts`; the harness job runs the self-test, the product-name check, `ci-render.sh check` and the fixture checks.
- Guard (`guard.yml`): job `harden-guard`, `guard.sh ci` from the base commit, on every PR into `ci.branches`.
- DAST (`dast.yml`): job `zap-baseline`, ZAP baseline against `ci.dast.url`, on PRs labelled `harden` (or `ci.dast.branch_prefix`). Report-only.
Project hooks, all optional except `ci-serve.sh` for DAST, run from the project folder: `project/hooks/ci-setup.sh` (toolchain; gets `CLAUDEX_CI_JOB` = `app`, `dast` or an own-job check name; runs as the runner user), `project/hooks/ci-serve.sh` (build and start the app in the background, then return), `project/hooks/ci-report.sh` (print report totals).

## Gap file: `<spec>/gaps/G<n>.json`

`{"question", "options": [{"id","summary","tradeoff"}] (2-3), "recommendation", "risk_if_wrong", "size": "small"|"big"}`

`gaps.sh show <file>` checks a gap file against this shape and prints it as one line of JSON, or exits 1. The build workflow passes that output to the impact rating, so the rating sees the question, options, recommendation and risk. A gap file that fails the check is rated High and parked for the owner.

## `decisions.md`

One line per decision: `- <decision> (<log id>, <gap id>)`. Wins over `spec.md` on conflict. A restart folds it into the new spec and clears it.

## Review verdict (review node output)

`{"verdict": "approve"|"changes_requested", "ac": [{"ac","status": "met"|"partial"|"missing","evidence"}], "findings": [{"severity": "critical"|"important"|"minor","file","issue"}], "test_edit_rulings": [{"file","ruling": "accept"|"reject","why"}], "cannot_verify": [str]}`

## Verifier

After the review, `ship.yaml` checks the reviewer's claims in three layers, then `verify-gate.sh` sets the handoff. The gate can only lower it (`ready` → `draft`, or → `stop`), never raise it.

```
verdict → verify-claims (L1) → verify-base (2a) → judge-pack → verify-judge (2b) → verify-gate
```

**Layer 1, `verify-claims.sh <review-dir> <review.json> <reviewed-head>`** (no model) prints `{"ok": bool, "contradicted": int, "unverified": int, "claims": [{"kind": "ac"|"test_edit", "claim", "status": "verified"|"unverified"|"contradicted", "reason"}]}`. For each criterion the review marked `met`: the evidence must cite a file path, every cited path must exist at the reviewed head, and every "double-quoted" name must appear in a cited test file. Every file in `fix-test-edits.txt` must have a ruling, and every ruling must name a listed file. It exits 1 when an input is unreadable.

**2a, `verify-base.sh <review.json> <verify-claims.json> <reviewed-head> <out-dir>`** (no model) runs each test cited for a criterion Layer 1 verified against the code before the change: a scratch worktree at the merge base of `origin/<base_branch>` and the head, with every changed test file and `test_config[]` file copied from the head. It runs `hooks.pre_checks`, then `verify.base_setup`, then the `verify.runners[]` command whose glob matches the test path (from the app folder), and reads per-test results from JUnit XML. A test that fails there twice depends on the change. Prints `{"ok", "open": int, "needs_judge": "yes"|"no", "claims": [{"ac", "status": "verified"|"open", "reason", "detail"?, "runs": [{"file","name","first","second","log"}]}]}`, with `reason` one of `fails_on_base`, `passes_on_base`, `mixed_on_base`, `flaky_on_base`, `not_runnable`. Runner placeholders: `{file}`, `{name}` (the regex-escaped cited test name; the option carrying `{name}` is dropped when there is none) and `{junit}`. Test names come from model output, so values never enter the command text: each placeholder becomes `"$VB_FILE"`, `"$VB_NAME"` or `"$VB_JUNIT"` and the values are passed in the environment. Stops starting runs after `verify.budget_minutes`. Exits 1 only when an input is unreadable.

**2b, `verify-judge`** (Codex; `models.verify.model` and `.effort`) runs only when 2a left claims open. Its only input is `judge-pack.sh`'s pack: per open claim, the criterion, the evidence, the 2a result and log tail, the cited test file and its local imports (one level, 20 KB each), then the app diff without test files (60 KB). It answers per claim `verified`, `overstated`, `contradicted` or `unverified`, each with a `quote` copied from the pack. It is not a loop node, because Archon ignores `effort` on loop nodes.

**Gate, `verify-gate.sh <artifacts-dir> <verdict-handoff> <judge-state>`** prints and saves (`verify-gate.json`) `{"handoff", "draft_reason": ""|"review"|"verifier", "ok", "contradicted", "unverified", "reasons": [str]}`, and writes `verify-report.md` (the PR body table: claim × Layer 1 / 2a / 2b with the judge's quote).

- `draft`: Layer 1 contradicted or couldn't run; 2a couldn't run; 2b was needed and didn't complete or its output was unreadable; 2b called a claim `contradicted` with a quote found in the pack (fail closed throughout).
- A 2b verdict whose quote isn't in the pack becomes `unverified`, so an invented quote decides nothing.
- `stop`: HEAD or `git status --porcelain` changed while 2b ran. Archon runs Codex nodes with full access and ignores `allowed_tools` on them, so this is the guard. Nothing is pushed and the owner gets a nudge.
- `overstated` and `unverified` claims are listed in the PR body only.

A draft, in either tier, opens as a draft PR, skips the merge gate and records `pr-draft` (see Owner decision). The judge's output is read from Archon's outcomes file, never substituted into a shell script.

## Owner decision

A draft PR (state `pr-draft`: the review did not approve a HARDEN feature, or the verifier contradicted the review) waits for the owner. Whichever agent orchestrates, the decision is a GitHub label, because GitHub records who added it and an agent can't forge that under the owner's login. Chat answers, including Archon `wait` answers, are not decisions: Archon records but does not check who answers.

- The ship workflow labels a draft PR `needs-owner` and sends a nudge. A re-ship that is no longer a draft removes `needs-owner`.
- The owner labels the PR `owner:accept` (the claims are fine; dependent features may start) or `owner:rework` (send it back).
- `forge.sh owner-decision <pr-or-branch>` prints `{"decision": "accept"|"rework"|"none", "pr", "ignored": [str]}`. A label counts only if the last `labeled` event for it names `owner`. Labels added by anyone else are listed in `ignored`. Both labels present means `rework`. It exits 4 if it can't read the labels or events, or the config has no `owner`.
- `feature.sh start <id> <from>` refuses (exit 5) to start a new worktree on a branch whose feature is in `pr-draft` unless the decision is `accept`, and sends a nudge naming the blocking feature. It resolves `<from>` to one commit, reads the dependency's checkpoint from that commit, and creates the new branch at that same commit, so the decision applies to the code the feature starts from. A checkpoint committed on a feature branch isn't in the main checkout's `state/`, so the caller's `state/` is read only when that commit has none. An unresolvable `<from>` exits 1.

## Worktrees: `feature.sh`

`feature.sh start <id> [from]` prints the feature's worktree path (the project folder inside it); `path <id>` prints it or exits 1; `root` prints this project's worktree folder. Worktrees live in `<main checkout>/../.claudex-wt/<repo>-<key>/<id>`, where `<key>` hashes the repository's Git common directory and the project's path in it, so two products, or two projects in one repo, that both have an `F1` get separate worktrees. An existing folder is reused only if it is a worktree of this repository on the feature's branch; otherwise `start` exits 6 and changes nothing. A failed `git worktree add` exits 1.

Orchestrator duties: on exit 5, carry on with features that don't depend on the blocked one, including `claudex-design` for dependent features, and retry when nothing else is left. On `rework`, re-run `claudex-build` for that feature with the PR's findings, then ship it again. Never add or remove `owner:*` labels.

## Nudge: `nudge.sh`

`nudge.sh <pr-or-branch> <title> <message>` sends a one-way notice; it never carries a decision. `CLAUDEX_NUDGE` picks the channel:

- `github` (default): a PR comment that @mentions `owner`, delivered through GitHub Mobile. GitHub doesn't notify you of your own activity, so it reaches the owner only when `gh` is logged in as a bot or app account; logged in as the owner, it still posts but says so in `reason`. A title is sent once per PR (a hidden marker in the comment), so retries don't spam.
- `ntfy`: posts to `CLAUDEX_NTFY_TOPIC` on `CLAUDEX_NTFY_SERVER` (default `https://ntfy.sh`); needs the ntfy app. No topic: nothing is sent.
- `none`: nothing is sent.

It always exits 0 and prints `{"sent": bool, "via", "reason"?}`.

## Codex effort: `codex-effort.sh`

Archon ignores `effort` on loop nodes (Archon 0.17.1 says so in `archon validate`; Codex's session logs show no effort for them). So build's `implement` and ship's `fix` loops get it from the project's `.codex/config.toml`, which Codex reads for sessions in that folder; a node's own `effort` still wins. `codex-effort.sh set <effort> [stamp]` writes `model_reasoning_effort` there (other lines kept) before the loop. `install.sh` adds `/.codex/` to the managed `.gitignore` block, so the loops' commits don't pick it up.

`codex-effort.sh audit <stamp> <expected> [label]` reads Codex's own session logs (`${CODEX_HOME:-~/.codex}/sessions`) written since the stamp whose working folder is the project, and prints `{"label","expected","project_config","calls","at_expected","ok","sessions":[{"session","cwd","model","effort"}]}`; a session with no effort counts as `default`. `ok` needs the project file to hold the expected effort (a matching user default alone doesn't count), at least one call, and every call at the expected effort. `record <feature> <audit>` appends it (without `sessions`) to the state file's `codex_effort.runs`; `codex_effort.ok` is true only while every run is ok. A failed run stays failed: the code it wrote is still in the branch. The owner clears it by removing `codex_effort` from the state file after checking that code.

Build runs the audit after `implement` (node `effort-audit`) and records it; a HARDEN build with a failed audit checkpoints as `effort-failed`. Ship's `brief` node refuses a HARDEN feature whose `codex_effort.ok` isn't true, and its `fix-effort` node stops a HARDEN ship when a fix-round call ran at another effort.

## Adversarial review: `redteam.sh`

HARDEN ship runs two checks that models perform and the harness judges (`scripts/redteam.sh`, nodes `sec-pack`, `sec-review`, `sec-filter`, `redteam`, `probes`, `probe-regress`):

- **Security review.** A fresh review model (`models.review.high`, no tools) gets the diff pack, the threat model, `harness/hardening/CHECKLIST.md` (and `harden.checklist_extra`) and the tail of the logs matched by `harden.redteam.scanner_logs[]`. Each finding has `severity`, `file`, `line` and `ref`. `redteam.sh filter` keeps a finding only when it names a file, a line (integer, 1 or more) and a `ref` that is an abuse case row of the threat model (`A<n>`) or a checklist id; the rest are dropped and counted by reason in `sec-filter` (`{"kept","dropped","reasons","blocking"}`). `blocking` counts kept critical and important findings. The ordinary review keeps the acceptance-criteria job and the test-edit rulings.
- **Red team.** A fresh build-model session at the build effort writes one probe per abuse case, `<spec folder>/probes/A<n>-<name>.sh`. A probe exits 0 when the attack **succeeded**, 1 when it did not; any other code, or running past `harden.redteam.timeout_s`, is an error. `redteam.sh run` is the only thing that counts: it starts the app (`harden.redteam.start`, answering at `harden.redteam.url`), runs every probe from a clean environment (`PATH`, an empty `HOME`, `BASE_URL`, and the `KEY=VALUE` lines the `harden.redteam.accounts` hook prints for two seeded accounts), and writes `probe-results.json` (probe, sha256, exit code, outcome `succeeded|failed|error|missing`) with each probe's output in `probe-logs/`. An abuse case with no probe is `missing`. The model's own summary is only compared: `redteam.sh verdict` follows exit codes and lists disagreements. It blocks (exit 1) on any succeeded, errored or missing probe. The script does not isolate the network; run the red team where the sandbox does (the lab environment's allowlist, or the project's container).
- **Verdict and PR.** The ship verdict is `draft` for a HARDEN feature when the review did not approve, a kept critical or important security finding exists, or any probe is blocked; a missing security review, probe, guard or mutation result fails its gate (the PR is a draft); it stops only when there is no completed review. The PR body lists kept findings, the drop count and the probe results.
- **Regression rule.** When a probe succeeded, `probe-regress` commits the probes, writes `<name>.sh` and `<name>.regress.sh` (passes only when the attack no longer succeeds) into the first concrete directory of `harden.tests_first.paths`, and opens the tests-first PR. The owner merges it into the feature branch before the fix.

## Deterministic verdict: `verdict.sh`, `mutation.sh`

A HARDEN ship's PR is a normal (non-draft) PR only when `verdict.sh` passes every gate; a model's approval is one input. Gates: `review` (verdict approve, no rejected test edit), `checks` (every check green, which includes the matrix, audit, scanners and the guard), `security` (no kept critical or important finding), `probes` (none succeeded, errored or missing), `guard` (`guard.sh local` on the reviewed head: no protected-path edit), `mutation`. A missing or unreadable input fails its gate. The ship verdict reports `gates` and `reasons`; the PR body lists them. The engine never merges a HARDEN PR whatever the verdict says.

`mutation.sh run` runs `harden.mutation.run`, reads the Stryker JSON report at `harden.mutation.report` (default `reports/mutation/mutation.json`) and scores the files matching `harden.mutation.paths[]`: (Killed + Timeout) / (Killed + Timeout + Survived + NoCoverage), in percent. `harden.mutation.floor` is a number, or `null` to record the score only (set it to the first measured score afterwards). Without `harden.mutation.run` the gate is not enforced, and the PR says so.

Fix rounds: `fix_rounds` (default 2). When checks are still red after them the feature's state is `stuck` (node `stuck`, then the run is cancelled).

## Risk rating: `risk.sh`

`risk.sh rate <rater-a.json> <rater-b.json> [--prior <risk.json>] [--keywords "w1,w2"] [--out <file>]`. A rater file is `{"factors": {<16 keys>: {"score": 0-9, "reason": str}}, "data_classes": [str]}`; the keys are in `harness/risk/OWASP-RRM.md`. Per factor the higher score is used. Likelihood is the mean of the 8 likelihood factors; technical and business impact are the means of their 4 factors; impact is the higher of the two. LOW is below 3, MEDIUM below 6, HIGH from 6. Severity comes from the OWASP matrix. The decision rule is the config's `risk`: HARDEN (and TIER high) when severity is in `harden_if_any.severity`, impact level equals `harden_if_any.impact_level`, any factor in `harden_if_any.factor_at_least` is at or above its value, or `data_classes` holds one of `harden_if_any.data_classes`; TIER high without HARDEN when severity is in `tier_high_if.severity`; otherwise normal. With `--prior`, a prior HARDEN or TIER high stays on (`held_by_prior`); `raised` says the new rating is higher than the prior. With `--keywords`, a keyword match and a non-HARDEN result add `disagreement`. Output: `{likelihood, likelihood_level, technical, business, impact, impact_level, severity, tier, harden, rule_fired[], raised, held_by_prior, data_classes[], factors[{factor,a,b,used,differ,reason_a,reason_b}], keywords_found[], disagreement?}`. An invalid rater file prints `{"error"}` and exits 1.

The `claudex-risk` workflow (message: the brief's first line, an optional `STAGE <initial|specify|plan|gap|paths>` line, then the issue text) runs two fresh raters with no tools (`models.risk.a`, default the high-tier review model; `models.risk.b`, default the build model, both at high effort), then `risk.sh`, then `risk-apply.sh`, and prints the brief's first line (`TIER` and `HARDEN`). `risk-apply.sh <feature> <risk.json> <stage> [base-ref]` writes `risk.json` and `risk.md` into the feature's spec folder (`state/<feature>.risk.json` before one exists) and records `.risk` in the state file (`stage, tier, harden, severity, rule_fired, at, disagreement?, rated_paths`). It only ever turns `.harden` on. When a rating turns HARDEN on for a feature whose state is `built`, `incomplete`, `gap`, `rerate-needed` or `effort-failed`, the state becomes `escalated` (committed by `checkpoint.sh`): re-run design as TIER high HARDEN, then tests first, then build; the code on the branch stays and the HARDEN review diffs the whole branch. Re-rating happens after `specify`, after `plan`, when a build gap is rated High, and when `risk-trigger.sh paths <feature> [base-ref]` finds changed files matching `risk.sensitive_paths[]` that are not in `.risk.rated_paths`; build's checkpoint then records state `rerate-needed` instead of `built` until `risk-apply.sh ... paths` runs. Keywords (`harden.keywords`) no longer turn HARDEN on: `brief.sh` prints the matches as `keyword_hits`, and a match with a rating that is not HARDEN is recorded as `disagreement`. The first-line flag `HARDEN` still turns it on by hand.

## Evidence pack: `evidence-pack.sh`

A HARDEN PR body ends with the evidence pack, built by `evidence-pack.sh <artifacts-dir> <feature> [blob-base-url]` only from files the run wrote. Sections: threat model (link and sha256, abuse case count), risk rating (`risk.json`: severity, outcome, rules, any keyword disagreement), checks (count and failed names), probe table (case, probe, result), scanners (the checks matching `harden.scanner_checks[]`, default names containing semgrep, gitleaks, audit, secret, scan or guard; plus the security review's kept and dropped counts), mutation score and floor, test edits since the post-build commit, open items (the verdict's reasons, kept security findings, probe disagreements) and the review's cannot-verify list. A source that is missing is stated as "not available", never left out.

## Crypto, one-time codes and secrets

`hardening/crypto.md` is a second checklist, C1 to C8: no custom crypto, known-answer tests (RFC 4226 and RFC 6238 vectors for one-time codes), constant-time comparison, one-time-code rules (attempt limits, single use, replay), authenticated encryption with a unique nonce and a key outside the database, password hashing, secrets at rest and recovery codes. It loads when the risk rating's `data_classes` (stored in state as `.risk.data_classes`) include a class mapped by `harden.class_checklists`. Then `brief.sh` adds the C items to the plan, threat-model and red-team text (`harden_redteam`), `threat-model.sh` accepts C1 to C8 as well as H1 to H10, and the security review and red team read the file.

Two CI jobs in the guard workflow enforce the rest, both run from the base commit:
- `crypto-deps.sh check <base> [head]` fails when a change adds a dependency whose name looks like crypto, a one-time-code library or a hash (built-in patterns plus `harden.crypto_deps.patterns[]`) and is not in the owner's list. The list is a file the owner edits, so a PR that adds a library also needs the owner to approve the list.
- `crypto-review.sh ci <pr> <base> <head>` fails a PR that changes a feature state listing a class from `harden.crypto_review.classes[]` until the owner adds the label `crypto-reviewed` (an outside review was done) or `crypto-review-deferred` (a recorded decision to defer). GitHub's event log must show the owner added it. It fails closed when GitHub can't be read. The engine never adds either label.

## Checkpoint: `state/<feature>.json`

`{"feature","state","next","branch","head","gaps_mid_build","at","spec_dir","harden"?,"postbuild"?,"codex_effort"?}`. `checkpoint.sh` updates the file in place and keeps fields it doesn't set. Ship states: `stuck` (checks red after the fix rounds). Build states: `built`, `incomplete`, `gap`, `effort-failed`, `rerate-needed`, `escalated` (HARDEN, see Codex effort). State `built` also records `postbuild`, the commit the build ended on. `brief.sh` adds `"harden": true` when HARDEN turns on. If the file isn't valid JSON or can't be written, `checkpoint.sh` and `brief.sh` exit 1 and the workflow node fails. `checkpoint.sh` commits the file and exits 0 only when the commit's tree holds exactly the file it wrote; a rejected commit (a hook, for example) exits 1. Recording the transition the last commit already recorded (same subject `checkpoint: <feature> <state>`, same fields apart from `at`, `head` and `postbuild`) is a success with no new commit.

Ship states: `reviewed` or `changes-requested` (at push), then `merged`, `pr-open` or `pr-draft`. `merged` is recorded only when `forge.sh pr-merged <branch> <pushed head> <base>` confirms it from GitHub; otherwise the feature stays `pr-open` and `next` says the merge wasn't confirmed.

`spec_dir` is the feature's spec folder relative to the project root (for example `specs/004-auth-own-todos`). The design workflow records it once, as the single folder Spec Kit created during that run (`scripts/spec.sh new`), and later checkpoints keep it. Build, ship and the review pack read it with `scripts/spec.sh get <feature>` and fail if it is missing. No step picks a spec folder by number or as the newest, because two branches can create the same number.

## Guard: `guard.sh`

`guard.sh local [base-ref]`: when `CLAUDEX_AGENT=1` (the build, ship and CI-fix workflows set it for `checks.sh`), fails if `base...HEAD`, uncommitted or untracked files touch `guard.protected`. Otherwise passes with a note. `checks.sh` runs it as the `guard` check.
`guard.sh ci <pr> <base-sha> <head-sha>`: fails if the PR is agent work (label now or ever, or an agent login) and its diff touches `guard.protected`. Fails closed when GitHub can't be read. CI (the guard workflow rendered from `templates/guard.yml`, `pull_request`) runs the base commit's copy of the script and config in a separate worktree, so a PR can't change the guard it is checked by; a change to the workflow file itself is a `.github/` change for Code Owner review.
Output lists every protected file touched. Exit 0 pass, 1 fail, 2 usage.

## Forge request: `state/forge/<time>-<op>.json`

`forge.sh` and `nudge.sh` call GitHub's REST API only (`gh api`), because some environments, such as cloud sessions behind a proxy, refuse the GraphQL API that `gh pr` and `gh issue` use. "With `gh`" below means `gh api` can read the repo (`forge.sh available`). The one GraphQL call left is `gh pr ready`, which a re-ship uses to turn an existing PR into a draft or back; REST has no call for it, so in those environments that re-ship exits 1. A new PR opens as a draft through REST. A `<pr>` argument may be a branch: its open PR, or else its newest. The self-test's fake `gh` answers only `gh api` and `gh pr ready`, and a lint test fails on any other `gh` subcommand in the scripts or templates.

`{"op": "pr-create"|"issue-create"|"merge"|"pr-merged", "args": [...], "label", "note"?}`. With `gh`, `pr-merged <pr> [head-sha] [base]` prints `{"merged","merge_sha","merged_by","base","head_sha","ok"}` and exits 0 only when the PR is merged and, if given, its merged head and base match; `merge <pr> [head-sha]` merges only that head (the REST merge call with `sha`). Written when `gh api` can't read the repo; the orchestrator carries it out. A fifth `pr-create` arg is an extra label for the PR (`harden`); a sixth, `draft`, opens it as a draft. With `gh`, a re-ship updates the branch's open PR (body, label, draft state) instead of opening a second one. A `pr-create` request carries `agent_label`; the orchestrator adds that label. With `gh`, every PR gets `guard.agent_label`, and `CLAUDEX_BOT_TOKEN`, when set, is used as `GH_TOKEN`. A `merge` request carries a note: a PR labelled `harden` is merged only by the owner.

## Review pack: `review-pack.sh`

Writes the reviewer's input and `head.txt` (`Reviewed head: <sha>`, `Test edits listed since: <sha>`). Exits 1 if the base ref or fix base can't be found, a `git diff` fails, the fix base isn't in the branch's history, or the diff against the base is empty. The ship node fails with it, so no review runs.

## Ship verdict (verdict node output)

`{"from","pass","handoff": "ready"|"draft"|"stop","reviewed_head","harden_test_edits": [str],"error"?}`. `ready`: approved. `draft`: HARDEN and not approved; the PR opens as a draft with the findings and rejected test edits in its body. `stop`: not approved without HARDEN, or no completed review or an incomplete pack; the run is cancelled and nothing is pushed. The verify gate can still turn `ready` into `draft`, or stop the run (see Verifier). The push node fails if anything but `state/` changed between the reviewed head and the pushed head.

## Brief

The run message: first line `FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN]`, second line a one-line title (used as the PR title), then the issue or brief text. If the second line is blank or a Markdown heading, the PR title is `<id> (issue #<n>)`.

## HARDEN

Security hardening for one feature. It is on when the brief's first line ends in `HARDEN` (written by `claudex-risk` from the rating, or by hand), or when `state/<feature>.json` already says `"harden": true`. `brief.sh` records it there, so design, build, ship and CI-fix keep it even if a later brief is shorter. Nothing in a run turns it off, and a HARDEN brief must be `TIER high` (`brief.sh` refuses otherwise). When on:

- After `specify`, the design workflow writes `specs/<feature>/threat-model.md` (model `models.threat_model.model`, effort `models.threat_model.effort`; default the high-tier spec model at `high`). It has Assets, Actors, Entry points (from `harden.threat_model`) and an Abuse cases table, each row mapped to H items. `threat-model.sh check` validates it deterministically, and the run stops if the check fails. The plan gets a tested task for every abuse case, and the spec approval gate covers the threat model.
- High effort is real. Build's `implement` and ship's `fix` loops run at the tier's `models.build.effort` through `codex-effort.sh` (Archon ignores `effort` on loops), and every call is audited from Codex's own logs. A HARDEN ship refuses a failed or missing audit (see Codex effort).
- Tests first. After the spec gate, the design workflow writes the abuse-case acceptance tests (one or more per threat-model abuse case, plus any expected-outcome data the suite reads) under `harden.tests_first.paths`. `tests-first.sh open` commits them on `<feature-branch><branch_suffix>`, pushes it, and opens a PR **into the feature branch** with the `tests-first` label; it refuses any file outside the paths. The owner reviews and merges it there, so the base branch stays green while the tests fail. The build workflow's first node, `tests-first.sh gate`, refuses a HARDEN build until that PR is merged into the feature branch by `owner` or a login in `tests_first.approvers` (never an agent login) and its merge commit is in the branch; it records `tests_first.merge_sha` in the state file.
- Guard and tests first. A PR labelled `tests-first` passes `guard.sh ci` only if every file it changes is under the tests-first paths; Code Owner review and the owner's merge still apply. In an agent PR, a protected file under those paths is allowed only if it is byte-identical to its copy in an owner-merged tests-first PR into the PR's head branch (read from GitHub; only a merge by `owner` or a listed approver counts). Locally the same check uses `tests_first.merge_sha` from `state/*.json`; CI is the authority. Any edit to those tests in the build is a protected-path failure.
- The planner adds a Hardening section to `plan.md`: one task per item in `harness/hardening/CHECKLIST.md` (and `harden.checklist_extra`), each with a test, or marked n/a with a reason.
- The builder, fix, address and CI-fix rounds are told those tests and test config are final once committed, and to say why if they change one.
- The reviewer checks every checklist item; an item that applies and isn't done is an important finding.
- Test and test-config files changed since the post-build commit (`postbuild` in the state file) are listed in the PR body for the owner, whatever the reviewer ruled. This covers fix, address and CI-fix rounds across re-ships. Ship refuses to start without `postbuild`, and fails if the list can't be built.
- The PR body names the reviewed head and the pushed head.
- If the review doesn't approve, the PR opens as a draft with the findings visible, instead of the run ending with no PR.
- The PR gets the `harden` label and a body line saying the owner merges it.
- The engine never merges it (code, not prompt): `merge-gate` is skipped and `checkpoint-harden` records `pr-open` (or `pr-draft`). `forge.sh merge` also refuses a PR labelled `harden`, and refuses any merge when it can't read the labels.

Owner delegation does not lift any of this. The hard block on merging is outside the harness: branch protection on the base branch that requires the owner's review. Without it, anyone with the owner's token can still merge.

Known limit: if the base branch is merged into the feature branch after the build, test files changed by that merge are listed too.

## Metrics: `metrics.py`

`metrics.py --project <name> --path <dir> [--path <dir>]...` reads Archon's run history (`~/.archon/archon.db`, shared by every project on the machine) and keeps only runs whose `working_path` is under one of the given folders. The eval workflow passes the project folder and its worktree folder (`feature.sh root`). Each feature is keyed `<project>:<feature id>`, so two products' `F1` stay apart. With `--path` and a database that has no `working_path` column, it fails instead of counting every run.
