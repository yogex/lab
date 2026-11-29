# F2 specification

## Summary
Todos can have a due date, and a month calendar shows todos on their dates.

## Acceptance criteria
- AC1: The `todos` collection gains an optional `dueDate` field (date only, no time), with a migration. Existing todos keep working with no due date.
- AC2: When adding a todo, the user can optionally pick a due date; the list shows the due date next to the title.
- AC3: A calendar page at `/calendar` shows the current month as a grid of weeks (Monday first), with each todo's title in its due-date cell. Todos without a due date are not shown on the calendar.
- AC4: Previous / next month controls change the month shown; the URL reflects the month (e.g. `/calendar?month=2026-12`) so it can be reloaded or shared.
- AC5: Today's date cell is visually marked; completed todos are shown struck through on the calendar.
- AC6: Unit tests cover month-grid generation (month boundaries, leap February, a month starting on Sunday); Playwright tests cover AC2–AC4.

## Out of scope
Week/day views, drag and drop, time of day, time zones beyond the browser's local zone, reminders, recurring todos.

## Dependency

The F1 todo collection and list must be integrated before implementation.
