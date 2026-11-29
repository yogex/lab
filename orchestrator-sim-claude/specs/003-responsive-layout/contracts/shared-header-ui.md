# Contract: Shared header (all frontend pages)

Rendered once by `src/app/(frontend)/layout.tsx` on `/`, `/calendar` and every `?month=` / `?day=` variant. Replaces the per-page `nav.app-nav` links from F1/F2. Tests rely on these roles and names.

| Element | Role / locator | Name / text / attributes |
|---|---|---|
| Header | `banner` (`<header class="site-header">`, direct child of `<body>`), exactly one per page | — |
| App name | plain text in the banner (`span.site-name`), **not** a heading | `Todo + Calendar` |
| Navigation | `navigation` named `Main`, inside the banner | — |
| Todos link | `link`, exact name `Todos` | `href="/"`; `aria-current="page"` on `/` only |
| Calendar link | `link`, exact name `Calendar` | `href="/calendar"`; `aria-current="page"` on `/calendar` (any query) only |

## Rules

- Exactly one link has `aria-current="page"`; the current link also has a visible marker (e.g. underline/bold + colour), not colour alone.
- Pages keep their own `<h1>`: `Todo + Calendar` on `/`, `Calendar` on `/calendar`. No page has more than one `h1`.
- At 375px: both links visible (no menu), header within the viewport width (`flex-wrap: wrap` allowed), each link's box ≥ 44×44px.
- Current-page rule is `isCurrentPath(pathname, href)` in `src/lib/nav.ts`: `href === '/'` → `pathname === '/'`; otherwise `pathname === href || pathname.startsWith(href + '/')`.
