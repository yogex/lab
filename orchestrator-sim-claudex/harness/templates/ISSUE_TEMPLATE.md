<!-- The brief the engine receives starts with two lines: FEATURE <id> ISSUE #<n> TIER <normal|high> [HARDEN],
     then a one-line title, which becomes the PR title. This issue's text follows them. -->
## Summary
What the user can do after this ships, in one or two sentences.

## Acceptance criteria
- AC1: ...
- AC2: ...

## Risk tier
normal | high
<!-- high: sign-in, sessions, access to someone's data, secrets, personal data, hard to undo -->

## Hardening
yes | no
<!-- yes: add HARDEN to the brief's first line and use TIER high; see harness/hardening/CHECKLIST.md.
     The harden keywords in the config turn it on anyway. Hints in HTML comments are not matched. -->

## Out of scope
...
