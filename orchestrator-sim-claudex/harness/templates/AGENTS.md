# AGENTS.md (template)

Fill in for the project: where the app lives, its commands (match `project/claudex.json`), and its rules.
Keep these harness rules:

- Dependencies are installed before you start; don't run installs or anything needing the network.
- Tests first. Mark a plan task done only after its tests ran and passed.
- Never skip, delete or weaken a test. Never commit env files, databases or secrets.
- If the spec, plan and `decisions.md` don't answer something, write a gap file in `specs/<feature>/gaps/` and stop.
