#!/usr/bin/env python3
"""Expose a small repository and GitHub tool surface to an independent verifier."""
import json
import os
from pathlib import Path
import re
import sqlite3
import subprocess
import sys
from urllib.parse import unquote

FOLDER = Path(__file__).resolve().parents[1]
ROOT = FOLDER.parent
FINDINGS = FOLDER / "verification" / "FINDINGS.md"
RELATIVE_FINDINGS = str(FINDINGS.relative_to(ROOT))
LIMIT = 48_000


def path_for(relative, folder=FOLDER):
    path = (folder / relative).resolve(strict=True)
    components = path.relative_to(ROOT).parts
    if any(name == ".git" or name == "node_modules" or name.startswith(".env") for name in components):
        raise ValueError("path is outside the verifier input scope")
    return path


def run(*command, input_text=None, clean_environment=False):
    environment = {"PATH": "/usr/bin:/bin", "LANG": "C.UTF-8"} if clean_environment else dict(os.environ)
    environment.update(GIT_PAGER="cat", GIT_TERMINAL_PROMPT="0")
    result = subprocess.run(command, cwd=ROOT, env=environment, text=True,
                            input=input_text if input_text is not None else "",
                            capture_output=True, timeout=18, check=True)
    return result.stdout[:LIMIT]


def commit_ref(ref):
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9/_\-.]{0,127}", ref) or ".." in ref:
        raise ValueError("expected a single revision")
    return run("git", "rev-parse", "--verify", ref + "^{commit}").strip()


def read_file(path):
    return path_for(path).read_text()[:LIMIT]


def files():
    return run("git", "ls-files", "--", FOLDER.name, "orchestrator-sim-claude", ".github/workflows")


def git_show(ref, path):
    commit = commit_ref(ref)
    if not path:
        return run("git", "show", "--stat", "--no-ext-diff", "--no-textconv", commit, "--")
    resolved = path_for(path, ROOT)
    return run("git", "show", f"{commit}:{resolved.relative_to(ROOT)}")


def git_diff(before, after):
    return run("git", "diff", "--no-ext-diff", "--no-textconv", commit_ref(before),
               commit_ref(after), "--", FOLDER.name, ".github/workflows/orchestrator-sim-codex.yml")


def github_get(resource):
    decoded_path = unquote(resource.split("?", 1)[0])
    if (not re.fullmatch(r"[A-Za-z0-9?=&,._/%+-]{0,400}", resource)
            or not re.fullmatch(r"[A-Za-z0-9._/-]*", decoded_path) or ".." in decoded_path):
        raise ValueError("expected a path within the GitHub repository API")
    url = "https://api.github.com/repos/yogex/lab/" + resource.lstrip("/")
    return run("curl", "--fail", "--silent", "--show-error", "--max-time", "12", url)


def jq_read(path, expression):
    if expression.lstrip().startswith("-") or re.search(r"\b(import|include|module|env|ENV)\b", expression):
        raise ValueError("expected a filter on the selected JSON document")
    return run("jq", "-M", expression, str(path_for(path)), clean_environment=True)


def sqlite_read(path, query):
    source = path_for(path)
    if source.suffix not in {".db", ".sqlite", ".sqlite3"}:
        raise ValueError("expected an in-scope SQLite database")
    with sqlite3.connect(source.as_uri() + "?mode=ro", uri=True) as db:
        db.enable_load_extension(False)
        db.execute("PRAGMA query_only=ON")
        db.set_authorizer(lambda action, *_: sqlite3.SQLITE_OK
                          if action in {sqlite3.SQLITE_SELECT, sqlite3.SQLITE_READ, sqlite3.SQLITE_FUNCTION}
                          else sqlite3.SQLITE_DENY)
        return json.dumps(db.execute(query).fetchmany(200), default=str)[:LIMIT]


def write_findings(markdown):
    if not markdown.strip() or len(markdown) > 200_000:
        raise ValueError("findings must be nonempty Markdown")
    with FINDINGS.open("x") as target:
        target.write(markdown)
    return RELATIVE_FINDINGS


def commit_findings():
    if run("git", "status", "--porcelain", "--untracked-files=all").splitlines() != ["?? " + RELATIVE_FINDINGS]:
        raise ValueError("the checkout must contain only the verifier findings")
    return run("git", "add", "--", RELATIVE_FINDINGS) + run(
        "git", "-c", "core.hooksPath=/dev/null", "commit", "--only", "--no-gpg-sign", "-m",
        "Verifier findings", "--", RELATIVE_FINDINGS)


TOOLS = {
    "read_file": (read_file, ["path"], "Read a path relative to orchestrator-sim-codex, or ../ for repository evidence."),
    "files": (files, [], "List the simulation and reference files."),
    "git_show": (git_show, ["ref", "path"], "Read a commit or its repository-relative path. Empty path shows commit metadata."),
    "git_diff": (git_diff, ["before", "after"], "Read the simulation diff between two revisions."),
    "github_get": (github_get, ["resource"], "Read an endpoint under the public yogex/lab GitHub API."),
    "jq_read": (jq_read, ["path", "expression"], "Run a jq filter against an in-scope JSON file."),
    "sqlite_read": (sqlite_read, ["path", "query"], "Run a read-only SQLite query against an in-scope database."),
    "write_findings": (write_findings, ["markdown"], "Write the complete findings once to verification/FINDINGS.md."),
    "commit_findings": (commit_findings, [], "Commit only the newly written findings with the required message."),
}


def request(method, params):
    if method == "initialize":
        return {"protocolVersion": params["protocolVersion"], "capabilities": {"tools": {}},
                "serverInfo": {"name": "simulation-verifier", "version": "1.0"}}
    if method == "tools/list":
        return {"tools": [{"name": name, "description": description, "inputSchema": {
            "type": "object", "properties": {argument: {"type": "string"} for argument in arguments},
            "required": arguments, "additionalProperties": False,
        }} for name, (_, arguments, description) in TOOLS.items()]}
    if method == "tools/call":
        try:
            fn, _, _ = TOOLS[params["name"]]
            return {"content": [{"type": "text", "text": fn(**params.get("arguments", {}))}]}
        except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError, sqlite3.Error) as error:
            return {"content": [{"type": "text", "text": type(error).__name__ + " while accessing scoped evidence."}],
                    "isError": True}
    if method == "ping":
        return {}
    raise KeyError(method)


for line in sys.stdin:
    message = json.loads(line)
    if "id" not in message:
        continue
    response = {"jsonrpc": "2.0", "id": message["id"]}
    try:
        response["result"] = request(message["method"], message.get("params", {}))
    except KeyError:
        response["error"] = {"code": -32601, "message": "Method not supported"}
    print(json.dumps(response), flush=True)
