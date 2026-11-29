# Contract: Home page UI (`/`) — F3 delta

Extends F1/F2's home-page contracts ([F2](../../002-due-dates-calendar/contracts/home-page-ui.md)). Behaviour is unchanged; only navigation moves and sizes are guaranteed.

- The page's own `nav.app-nav` "Calendar" link is removed; navigation is the shared header ([shared-header-ui.md](./shared-header-ui.md)). The `link` named exactly `Calendar` with `href="/calendar"` still exists (now in the header), so F2's link test is unchanged.
- `<h1>` stays `Todo + Calendar`.

## Touch targets at 375px (boxes measured with `boundingBox()`)

| Control | Measured element | Minimum |
|---|---|---|
| Completion checkbox | the `label.todo-check` wrapping the `checkbox` named `Mark "<title>" complete` | 44×44 |
| Delete | `button` named `Delete "<title>"` | 44×44 |
| Add | `button` named `Add` | 44×44 |
| Header links | `link` `Todos`, `link` `Calendar` | 44×44 |

## Layout

- No horizontal scroll at 375px with a dated todo whose title is 200 chars with no spaces (`document.documentElement.scrollWidth <= clientWidth`).
