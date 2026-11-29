# Contract: Home page UI (`/`) — changes for F2

All locators from [F1's contract](../../001-todo-list/contracts/home-page-ui.md) stay the same. Additions:

| Element | Role / locator | Accessible name / text |
|---|---|---|
| Due-date input | `input[type=date]`, `getByLabel('Due date (optional)')` | label `Due date (optional)`; inside the `Add todo` form; optional; ≥ 44px tall |
| Due date in a list item | `time.todo-due` inside the `listitem` | `datetime="YYYY-MM-DD"`, visible text the same `YYYY-MM-DD`; absent when the todo has no due date |
| Link to calendar | `link` | `Calendar` → `/calendar` |
| Validation / error alert | `alert` (existing) | adds `Due date must be a valid date (YYYY-MM-DD)` (server or client) |

Behaviour:
- Submitting with a title and an empty date works exactly as in F1 (body sends `dueDate: null`).
- After a successful add, both the title and due-date inputs are cleared and the title input is refocused.
- Title and date sit on one row at desktop width and may wrap to two rows at 375px; no horizontal scroll.
