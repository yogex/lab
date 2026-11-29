## Summary
A visitor can manage a list of todos on the home page, stored in a Payload collection.

## Acceptance criteria
- AC1: A Payload collection `todos` exists with fields `title` (text, required, max 200 chars) and `completed` (checkbox, default false), plus a migration.
- AC2: The home page lists all todos, newest first, and shows an empty-state message when there are none.
- AC3: A user can add a todo by typing a title and pressing Enter or an Add button; it appears in the list without a full page reload. An empty or whitespace-only title is rejected with a visible message.
- AC4: A user can mark a todo complete (and back to not complete) with a checkbox; completed todos are visibly struck through; the state survives a page reload.
- AC5: A user can delete a todo; it disappears from the list and stays gone after reload.
- AC6: Playwright tests cover AC2–AC5; a unit test covers title validation.

## Out of scope
Due dates, calendar (F2); sign-in and per-user data (F4); reminders, sharing, recurring todos, deployment.
