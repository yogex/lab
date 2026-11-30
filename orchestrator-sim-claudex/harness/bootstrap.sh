#!/usr/bin/env bash
# Install the tools the harness needs, pinned. Idempotent. Run as root (cloud setup script or WSL).
set -e
retry() { for i in 1 2 3 4 5; do "$@" && return 0; sleep $((i * 15)); done; return 1; }
apt-get update -qq && apt-get install -y -qq bubblewrap sqlite3 jq
retry npm install -g @openai/codex@0.172.0
retry curl -fsSL -o /usr/local/bin/archon https://github.com/coleam00/Archon/releases/download/v0.17.1/archon-linux-x64
chmod +x /usr/local/bin/archon
export ARCHON_TELEMETRY_DISABLED=1
retry archon provider add claude
retry archon provider add codex
mkdir -p "$HOME/.archon"
claude_bin="${CLAUDE_BIN:-$(readlink -f "$(command -v claude)")}"; codex_bin="$(command -v codex)"
printf 'defaultAssistant: claude\nassistants:\n  claude:\n    claudeBinaryPath: %s\n  codex:\n    codexBinaryPath: %s\n' "$claude_bin" "$codex_bin" > "$HOME/.archon/config.yaml"
mkdir -p "$HOME/.codex"; grep -q "^model_reasoning_effort" "$HOME/.codex/config.toml" 2>/dev/null || echo 'model_reasoning_effort = "medium"' >> "$HOME/.codex/config.toml"
retry sh -c 'curl -fsSL https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz | tar xz -C /usr/local/bin gitleaks'
retry uv tool install --force specify-cli --from git+https://github.com/github/spec-kit.git@v1.4.5
retry npx --yes playwright@1.65.1 install-deps chromium webkit
codex --version && archon --version | head -1 && gitleaks version
