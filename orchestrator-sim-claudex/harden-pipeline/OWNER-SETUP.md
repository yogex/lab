# Owner setup for the HARDEN pipeline (issue #56, W1.3)

The orchestrator can't change these settings, and must not use your login to approximate them. You do them by hand.

**Order matters.** Do step 1 (merge), then step 2 (bot), then step 3 (protection). If you turn on protection first, you can't merge the orchestrator's PRs. Today they are authored by your own account (`yogex`, STATE-REVIEW B4), and GitHub doesn't let a PR's author approve it. So "require Code Owner review" would block every one of them.

## 1. Merge the Part A PR

Branch protection can only require the `harden-guard` check after `.github/workflows/claudex-guard.yml` is on `master`, because GitHub lists a check as requirable only once it has run.

## 2. A bot identity for agent PRs and merges

Pick one. A GitHub App is recommended: it has no seat or password, its permissions are per repository, and its PRs show as `<app-name>[bot]`.

**Option A: GitHub App (recommended)**

1. GitHub → Settings → Developer settings → GitHub Apps → **New GitHub App**.
   - Name: for example `yogex-bengine`. Homepage URL: the repo URL. Untick **Webhook → Active**.
   - Repository permissions: **Contents** read and write, **Pull requests** read and write, **Issues** read and write, **Metadata** read. Nothing else.
   - Where can it be installed: **Only on this account**.
2. Create it, then **Generate a private key** and keep the `.pem` file somewhere safe. Never put it in the repo.
3. **Install App** → only `yogex/lab`.
4. Repo → Settings → Secrets and variables → Actions → **Variables** → New variable:
   `CLAUDEX_AGENT_LOGIN` = `<app-slug>[bot]` (for example `yogex-bengine[bot]`). The guard workflow reads it.
5. Add the same login to `orchestrator-sim-claudex/project/claudex.json` → `guard.agent_logins` (the orchestrator can do this in a PR once you send the login).

**Option B: a machine user**

1. Create a second GitHub account, for example `yogex-bengine`. Turn on 2FA.
2. Invite it to `yogex/lab` with **Write** access (not Admin, not Maintain).
3. As that account: Settings → Developer settings → Fine-grained tokens → generate a token for `yogex/lab` only, with Contents, Pull requests and Issues read and write. Expiry: 90 days or less.
4. Set `CLAUDEX_AGENT_LOGIN` = `yogex-bengine` as in A.4, and add it to `guard.agent_logins` as in A.5.

**Giving the engine the bot's token.** `forge.sh` uses `CLAUDEX_BOT_TOKEN` when it is set (every `gh` call then runs as the bot). With an App, the token is an installation token minted from the private key, which lasts one hour.

- On a laptop: export `CLAUDEX_BOT_TOKEN` in the shell that runs the engine.
- In a Claude Code cloud session: **open item, not verified.** This session's GitHub access acts as the account that connected GitHub to Claude (you), and `git push` goes through the same connection. I haven't confirmed a supported way to make the session act as a bot instead. Until that is settled, cloud runs keep using your login, and the `bengine` label is how the guard knows a PR is the agent's.

## 3. Branch protection on `master`

Repo → Settings → Branches → **Add branch protection rule** (or edit the one for `master`):

- Branch name pattern: `master`
- **Require a pull request before merging**: on.
  - Required approvals: 1.
  - **Require review from Code Owners**: on. CODEOWNERS is `.github/CODEOWNERS` and names you for `todo-cal/tests/acceptance/`, `harness/`, `project/` and `.github/`.
  - Dismiss stale pull request approvals when new commits are pushed: on.
- **Require status checks to pass before merging**: on. Add **`harden-guard`**. The other checks (`harness (fixture smoke + product-name check)`, `app checks (same script as local)`) are optional. They only run when `orchestrator-sim-claudex/` changes, and a required check that never runs blocks unrelated PRs.
- **Do not allow bypassing the above settings** (this is "include administrators" / `enforce_admins`): on.
- Allow force pushes: off. Allow deletions: off.

The same thing from a terminal logged in as you (`gh auth login`), if you prefer:

```bash
gh api -X PUT repos/yogex/lab/branches/master/protection --input - <<'EOF'
{
  "required_status_checks": { "strict": false, "contexts": ["harden-guard"] },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "require_code_owner_reviews": true,
    "required_approving_review_count": 1,
    "dismiss_stale_reviews": true
  },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
EOF
```

Then tell the orchestrator the date you did it. V3 records `gh api repos/yogex/lab/branches/master/protection` and that date.

## What this does and doesn't block

- **Blocks:** an agent PR (label `bengine` now or ever, or author = the bot) that changes a protected path fails `harden-guard`, and protection stops it merging. Any PR touching a protected path needs your Code Owner review.
- **Doesn't block on its own:**
  - A PR can add its own workflow that reports a check named `harden-guard`. GitHub matches required checks by name. Your Code Owner review of `.github/` changes is what catches that.
  - Until step 2 is wired into the cloud session, anything holding your token can open a PR without the `bengine` label and pass the guard. Code Owner review still applies to it. With `enforce_admins` on, your token can't merge without that review either. [Likely: from GitHub's documented behaviour of `enforce_admins`. Not tested here; V3 records the settings only.]
- **Side effect on your own PRs:** you are the only Code Owner, and GitHub never lets a PR's author approve it. So once protection is on, a PR **you** author that touches a protected path can't merge, unless you add a second Code Owner or briefly switch protection off. PRs authored by the bot are fine: you approve them.
