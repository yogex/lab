# Pending decisions (owner)

F1 (#38) is paused at its clarify gate, Archon run `ea68f478-2b6b-4ee6-8295-4b017f90b204`. F2 to F4 build on F1, so the run waits for these.

## F1-q1 (High: access to data)

**Question:** Todos are shared and anonymous until F4 adds sign-in. Should the `todos` collection's Payload access rules allow public read, create, update and delete, or restrict the API until F4?

- **a**: Open access for all four operations. Matches the spec (shared, anonymous UI). Anyone who can reach the app can change or delete any todo through the REST API until F4.
- **b**: Open read only; writes go through server actions or routes that call Payload on the server. Narrower API, more code in F1, and F4 has to rework it anyway.
- **c**: Open for now, with a code comment and a `gap` note that F4 must tighten it. Same exposure as (a), but the debt is tracked.

**Recommendation (spec writer):** a. **Mine:** c. Same behaviour as (a) for this stand-in app, and it gives F4 an explicit item. The Claude run's F2 reviewers flagged exactly this (`overrideAccess`) as a later risk. [Judgement]

## F1-q2 (High by keyword "delete"; I'd rate it Medium)

**Question:** How should the UI behave when a toggle or delete request fails on the server? The spec only covers failed adds.

- **a**: Optimistic update, revert and show an error on failure. Snappier; needs rollback logic and tests.
- **b**: Wait for the server before updating the UI, show an error on failure. Simplest to test; the list always matches what's stored.
- **c**: Show an error and re-fetch the list. Self-healing; an extra request and a list that may jump.

**Recommendation (spec writer):** b. **Mine:** b.
