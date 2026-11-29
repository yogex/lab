# Contract: Sign-in, sign-up, sign-out and page gating (UI)

Locators below are what Playwright tests use; keep them stable.

## `/sign-up`

- `h1` "Create account". `form` with accessible name "Create account".
- `textbox` "Email" (`type=email`, `autocomplete=email`), password input labelled "Password" (`type=password`, `autocomplete=new-password`, hint "At least 8 characters."), `button` "Create account" (≥ 44px tall), hidden input `next`.
- Link "Sign in" → `/sign-in?next=<same next>`.
- Errors: `main` `role=alert` with one message:
  - empty email → `Enter your email.`; malformed → `Enter a valid email address.`
  - empty password → `Enter a password.`; < 8 → `Password must be at least 8 characters.`
  - duplicate → `An account with this email already exists.`
  - other → `Could not create the account. Please try again.`
- Success → signed in, redirect to `safeNextPath(next)` (default `/`, empty list "No todos yet.").
- Email value is kept after an error; password is cleared.

## `/sign-in`

- `h1` "Sign in". `form` "Sign in". Inputs "Email", "Password" (`autocomplete=current-password`), `button` "Sign in", hidden `next`. Link "Create account" → `/sign-up?next=…`.
- Client/server validation: empty email → `Enter your email.`; empty password → `Enter a password.`; malformed email → `Enter a valid email address.` (no length check on sign-in).
- Any credential failure (wrong password, unknown email, locked) → exactly `Email or password is incorrect.`; same markup, no field `aria-invalid` difference.
- Success → `safeNextPath(next)`.

## Gating

- `/`, `/calendar`, `/calendar?month=…&day=…` signed out → HTTP redirect to `/sign-in?next=<encoded original path+query>`; no todo markup in the response.
- `/sign-in`, `/sign-up` signed in → redirect to `/`.
- `next` that is not a safe same-site path (`//evil.test`, `https://…`, `/\evil`, `/api/...`, `/sign-in`) → `/`.

## Header (`SiteHeader`, extends F3 `shared-header-ui.md`)

- Signed in: banner with app name, `nav` "Main" (Todos, Calendar; F3 rules unchanged), signed-in email text, `button` "Sign out" (≥ 44×44px, no horizontal scroll at 375px with a long email — email wraps).
- Signed out: banner with app name only; no "Main" nav, no Sign out.
- "Sign out" → session cleared → `/sign-in`. Afterwards `/` redirects to sign-in and the previous token gets no todos from REST.

## Todo list session expiry

- Add/toggle/delete getting 401/403 → `role=alert` `Your session has ended. Please sign in again.` with link "Sign in" → `/sign-in?next=/`.
