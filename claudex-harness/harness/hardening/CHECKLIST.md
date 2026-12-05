# Hardening checklist

Used when a brief carries `HARDEN`. The planner turns each item that applies into a plan task with its own test. The builder works those tasks like any other. The reviewer checks every item and treats an item that applies but isn't done as an important finding.

An item that doesn't apply is marked `n/a` in the plan with a one-line reason. "Not needed" is not a reason.

| ID | Item | What "done" looks like |
|---|---|---|
| H1 | Access rules on every data type the change touches | A test for each type and each operation (list, read, create, update, delete) as: the owning user, a different user, and a signed-out caller. Only the owner succeeds, or the spec says otherwise |
| H2 | Ownership set by the server | A create or update that sends someone else's owner or user id stores the caller's id. Tested |
| H3 | Sign-in and account flows | Same response and similar timing for an unknown account and a wrong password, including empty and whitespace-only input. Changing a password or email asks for the current password. Tested |
| H4 | Sessions and cookies | Cookies are `HttpOnly`, `Secure` outside local development, and have a `SameSite` value. Sign-out ends the session on the server |
| H5 | Cross-site requests | Requests that change state are protected against cross-site request forgery: an origin check, a token, or `SameSite=Strict`, as the spec decides. Tested where the framework allows |
| H6 | Input | Every input from a request is validated on the server for type, length and allowed values, so client checks alone can't be relied on |
| H7 | Repeated attempts | Sign-in, sign-up and reset are rate-limited or slowed after repeated failures, or the spec records why not |
| H8 | Errors and logs | Errors shown to users or returned by the API reveal no stack traces, queries, ids of other users' data or secrets. Logs hold no passwords or tokens |
| H9 | Secrets | No secret in code, tests, fixtures or logs. Secrets come from the environment. The secret scan passes |
| H10 | Other ways in | Every other route to the same data (a second API, an admin panel, file or media uploads, exports) applies the same rules as H1. Tested or listed in `cannot_verify` |

Projects add their own items in the file named by `harden.checklist_extra` in the config.
