# F3 specification

## Summary
The app works well on a phone and on a desktop, proven by end-to-end journeys at both sizes.

## Acceptance criteria
- AC1: A shared header with navigation between the todo list (`/`) and the calendar (`/calendar`) on every page.
- AC2: At 375px width no page scrolls horizontally; the calendar remains usable (cells may show a count or truncated titles, and tapping a day shows that day's todos).
- AC3: Interactive controls (checkbox, delete, add, month navigation) have touch targets of at least 44×44px at phone size.
- AC4: Playwright journey tests run in both the `desktop` and `phone` projects: (a) add a todo with a due date, see it in the list and on the calendar; (b) complete it and see it struck through in both places; (c) delete it and see it gone from both.
- AC5: A Playwright test asserts no horizontal overflow at phone size on `/` and `/calendar`, and checks the 44px target size.

## Out of scope
Dark mode, offline support, native app, visual regression snapshots.

## Dependency

The F1 todo list and F2 calendar must be integrated before implementation.
