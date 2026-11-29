# Contract: Home page UI (`/`)

Accessible hooks the Playwright tests rely on. Builders must keep these names/roles stable.

| Element | Role / locator | Accessible name / text |
|---|---|---|
| Page heading | `heading` level 1 | `Todo + Calendar` (unchanged) |
| Add form | `form` | `Add todo` (`aria-label`) |
| Title input | `textbox` | `New todo` (label); no `maxLength` attribute |
| Add button | `button` | `Add`; disabled while creating |
| Validation / error message | `alert` | `Title is required` / `Title must be 200 characters max` / `Could not save. Please try again.`; cleared after a successful submit |
| Todo list | `list` | `Todos` (`aria-label`); items are `listitem`, newest first |
| Empty state | text | `No todos yet.` (shown instead of the list items when there are none) |
| Complete checkbox | `checkbox` in the item | `Mark "<title>" complete`; checked when completed; disabled while saving |
| Title text | `.todo-title` inside item | plain text; `text-decoration-line: line-through` when completed |
| Delete button | `button` in the item | `Delete "<title>"`; disabled while deleting |

Layout: checkbox, Add and Delete hit areas ≥ 44×44 px; no horizontal scroll at 375 px (`document.documentElement.scrollWidth <= clientWidth`); long titles wrap.

Behaviour: Enter in the input submits the form; the input clears and refocuses after a successful add; list changes only after a 2xx response.
