# Contract: REST API under F4 (`/api/users`, `/api/todos`)

Session = `payload-token` HTTP-only cookie (set by the sign-in/sign-up server actions or by `POST /api/users/login`). "A", "B" are signed-in users; "anon" has no cookie. Tests (AC5) assert the status sets listed, never a single brittle value where Payload may choose between two.

## Users

| Request | Who | Expected |
|---|---|---|
| `POST /api/users` `{ email, password }` | anyone | 201; email stored trimmed + lowercased |
| `POST /api/users` existing email (any case/spaces) | anyone | 400, `errors[].data.errors[]` has `path: 'email'` |
| `POST /api/users` password < 8 chars | anyone | 400, `path: 'password'`, message `Password must be at least 8 characters.` |
| `POST /api/users` malformed/empty email | anyone | 400, `path: 'email'` |
| `POST /api/users/login` wrong password / unknown email / locked | anyone | **401**, body `{ errors: [{ message: 'Email or password is incorrect.' }] }` — identical in all three cases |
| `POST /api/users/login` correct | anyone (not locked) | 200, sets cookie (7-day expiry) |
| `POST /api/users/logout` | A | 200, cookie cleared, session row removed; the old token is then rejected |
| `GET /api/users` | A | 200, `docs` = only A |
| `GET /api/users/<B id>` | A | 404 (or 403) |
| `PATCH/DELETE /api/users/<B id>` | A | 404 (or 403); B unchanged |
| `GET /api/users`, `/api/users/me` | anon | list 403 (or empty); `me` → `{ user: null }` |

## Todos

| Request | Who | Expected |
|---|---|---|
| `POST /api/todos` `{ title }` | A | 201, `doc.owner` = A (id or populated A) |
| `POST /api/todos` `{ title, owner: B.id }` | A | 201, `doc.owner` = **A** |
| `POST /api/todos` | anon | 401 or 403; nothing created |
| `GET /api/todos` | A | 200, only A's todos (never B's, never ownerless) |
| `GET /api/todos?where[owner][equals]=<B id>` | A | 200, 0 docs |
| `GET /api/todos` | anon | 403, or 200 with 0 docs |
| `GET /api/todos/<A todo>` | B | 404 (or 403) |
| `GET /api/todos/<A todo>` | anon | 401/403/404 |
| `PATCH /api/todos/<A todo>` `{ title }` | B | 404 (or 403); A's todo unchanged |
| `PATCH /api/todos/<A todo>` `{ owner: B.id }` | A | 200, owner still A |
| `DELETE /api/todos/<A todo>` | B | 404 (or 403); still exists for A |
| `PATCH /api/todos?where[id][exists]=true` / `DELETE` same | B | only B's todos affected; A's count unchanged |
| any by-id on the ownerless seed todo | A or B | 404 (or 403) |
| `GET /api/todos?depth=1` | A | `owner` populated with A only; never `hash`, `salt`, other users' emails |

Error body shapes for 400 stay the F1 shape (`errors[].data.errors[]{path,message}`), via the `afterError` hooks.
