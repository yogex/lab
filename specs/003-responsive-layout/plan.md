# Implementation Plan: Responsive layout and desktop/phone journeys

**Branch**: `claude/f3-responsive` | **Date**: 2026-11-29 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/003-responsive-layout/spec.md` (GitHub issue #7)

## Summary

Add one shared header (`SiteHeader`, client component using `usePathname` for `aria-current="page"`) to the `(frontend)` layout, replacing the per-page nav links. Make the calendar work on phones with CSS only: one breakpoint (`max-width: 599px`) switches each in-month cell from F2's title list to a count badge, while the titles stay in the DOM/accessibility tree (visually hidden). Every in-month cell becomes a plain `Link` to `/calendar?month=YYYY-MM&day=YYYY-MM-DD`; `CalendarView` validates `day` against the shown month and renders a day panel (h3 + list, full titles, completed struck through, or an empty message) below the grid at every size. All listed controls get ≥ 44×44px boxes. Pure helpers (`isCurrentPath`, `parseSelectedDay`, `dayLabel`, `dayHref`) get Vitest tests; Playwright adds a layout spec (AC1–AC3, AC5, at exactly 375px) and a journey spec (AC4 a/b/c) that run in `desktop`, `phone` and CI `phone-webkit`. No schema or API change.

## Technical Context

**Language/Version**: TypeScript 5.7 (strict), Node 22.23.5

**Primary Dependencies**: Next.js 16.4 (App Router), React 19.2, Payload CMS 3.94.2. No new dependencies.

**Storage**: SQLite via `@payloadcms/db-sqlite`; unchanged (no migration)

**Testing**: Vitest 4 (`tests/unit/*.test.ts`); Playwright 1.63 (`tests/e2e/*.spec.ts`, projects `desktop` = Desktop Chrome 1280px, `phone` = Pixel 7 412px, CI `phone-webkit` = iPhone 13 390px); `page.setViewportSize({ width: 375, height: 812 })` for literal 375px checks; `page.clock.setFixedTime` for the current month

**Target Platform**: Modern desktop and mobile browsers (Chromium, WebKit); Node server (`next start`)

**Project Type**: Web application (single Next.js app with embedded Payload) in `todo-cal/`

**Performance Goals**: Selecting a day is one server navigation (same cost as F2's month change); no extra client JS beyond the header and panel scroll effect

**Constraints**: No horizontal scroll at 375px (SC-001); touch targets ≥ 44×44px (SC-002); no hydration mismatch (breakpoint in CSS only; `aria-current` from `usePathname` during SSR); dates never converted through a local-zone `Date` (F2 R1); existing F1/F2 tests stay green (only R12's documented update)

**Scale/Scope**: Two pages, one layout component, CSS, two new e2e specs, two new unit test files

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | How this plan complies | Status |
|---|---|---|
| I. ACs drive everything | Spec restates AC1–AC5 verbatim; every new test title starts with its F3 `ACn:`; no dark mode, offline, native app or visual snapshots; calendar stays read-only | PASS |
| II. Tests are the gate | Unit: `nav.test.ts` (AC1), `dayPanel.test.ts` (AC2). E2E (desktop + phone, + phone-webkit in CI): `layout.spec.ts` (AC1, AC2, AC3, AC5), `journey.spec.ts` (AC4a/b/c). No test skipped/deleted/weakened; the single F2 test whose phone-size assertion AC2 supersedes is re-pointed to the day panel with equal-strength assertions (research R12) | PASS |
| III. Payload is the backend | No schema change → no migration/types; `/calendar` still reads via Local API, home page via Local API + REST from the browser; no new DB/ORM | PASS |
| IV. Secrets out of git | No new secrets or fixtures with real data | PASS |
| V. Access is explicit | `Todos.access` unchanged; no new data path (`day=` only filters already-loaded todos) | PASS |
| VI. Simple & responsive | Plain server/client components and plain CSS in `styles.css`; one media query; no UI framework; 375px no-scroll and 44px targets are the feature itself | PASS |

**Post-design re-check (after Phase 1)**: PASS — design adds one client component, three pure helpers, CSS and a URL parameter; no dependencies, schema, access or API changes. The R12 test update is a justified re-targeting, not a weakening (see Complexity Tracking).

## Project Structure

### Documentation (this feature)

```text
specs/003-responsive-layout/
├── plan.md              # This file
├── research.md          # Phase 0 output (decisions R1–R12)
├── data-model.md        # Phase 1 output (no schema change; URL view state)
├── quickstart.md        # Phase 1 output
├── contracts/
│   ├── shared-header-ui.md   # banner, Main nav, Todos/Calendar, aria-current="page"
│   ├── calendar-page-ui.md   # day links, ?day=, count badge, day panel, breakpoint
│   └── home-page-ui.md       # nav moved to header, 44px targets, 375px layout
├── checklists/requirements.md
└── tasks.md             # Phase 2 output (/speckit-tasks — not created here)
```

### Source Code (`todo-cal/`)

```text
todo-cal/
├── src/
│   ├── lib/
│   │   ├── nav.ts                      # NEW: NAV_LINKS, isCurrentPath(pathname, href)
│   │   └── monthGrid.ts                # UPDATED: + dayLabel(iso), dayHref(shown, iso), parseSelectedDay(raw, shown)
│   └── app/(frontend)/
│       ├── layout.tsx                  # UPDATED: renders <SiteHeader /> before children
│       ├── SiteHeader.tsx              # NEW: 'use client'; banner + nav "Main" + aria-current
│       ├── page.tsx                    # UPDATED: remove nav.app-nav (keep h1)
│       ├── TodoList.tsx                # unchanged (targets already 44px; verify only)
│       ├── calendar/
│       │   ├── page.tsx                # UPDATED: remove nav.app-nav; read searchParams.day; pass day
│       │   └── CalendarView.tsx        # UPDATED: day links, count badge, selected marker, day panel, scroll effect
│       └── styles.css                  # UPDATED: site-header, breakpoint 599px, day link, count, selected, panel; drop .app-nav
└── tests/
    ├── unit/
    │   ├── nav.test.ts                 # NEW: AC1
    │   └── dayPanel.test.ts            # NEW: AC2
    └── e2e/
        ├── helpers/layout.ts           # NEW: expectNoHorizontalScroll(page), expectMinTarget(locator, 44), isPhoneWidth(page)
        ├── layout.spec.ts              # NEW: AC1, AC2, AC3, AC5
        ├── journey.spec.ts             # NEW: AC4 (a), (b), (c)
        └── calendar.spec.ts            # UPDATED: only the long-title test's phone-width branch (R12)
```

**Structure Decision**: Same single Next.js + Payload app in `todo-cal/`. Navigation lives in the `(frontend)` route-group layout so every frontend page gets it; pure logic in `src/lib/` for Vitest; presentation switches in CSS only.

## Design Notes

- **Header** (R1, R2): `<header class="site-header"><span class="site-name">Todo + Calendar</span><nav aria-label="Main">…</nav></header>`. Links via Next `Link`; `aria-current={isCurrentPath(pathname, href) ? 'page' : undefined}`. App name is not a heading (existing `h1` tests). `.site-header` is `display:flex; flex-wrap:wrap; align-items:center; justify-content:space-between`, inside the same max-width as `.app`.
- **Calendar cell markup** (R4, R5), in-month only:
  ```text
  td[data-date][.is-today][.is-selected][aria-current=date?]
    a.calendar-day-link[href][aria-label][aria-current=true?]
      span.calendar-day      (day number)
      span.calendar-count[aria-hidden]  (N, only if N > 0)
      ul.calendar-todos > li[data-completed?]   (F2, unchanged)
  ```
  Link: `display:flex; flex-direction:column; width:100%; min-height:44px` (desktop `min-height: 66px` so the F2 cell look is kept), `color: inherit; text-decoration: none`, `:focus-visible` outline. `td` keeps F2 classes/attributes.
- **Breakpoint** (R3): desktop `.calendar-count { display:none }`; `@media (max-width: 599px)`: `.calendar-count` visible (centred, bold), `.calendar-todos` gets the visually-hidden declarations, `td` height auto with link min-height 44px, `.app` padding `12px 8px`, header link padding reduced.
- **Selection** (R6): `page.tsx` → `const { month: rawMonth, day: rawDay } = await searchParams`, first value if array → `<CalendarView todos month day />`. In the view: `selected = shown ? parseSelectedDay(day, shown) : null`. Prev/Next hrefs unchanged (`?month=` only).
- **Day panel** (R7): after the table, only when `selected`; `byDate.get(selected) ?? []`; `h3#day-panel-heading` "Todos on {dayLabel}"; `useRef` + `useEffect([selected])` → `scrollIntoView({ block: 'nearest' })`. Titles `overflow-wrap:anywhere`.
- **Hydration**: no JS width checks; selected day derives from URL + `shown`. When `month=` is absent, `shown` is null on the server → F2's `Loading calendar…`, then panel renders on the client (consistent with F2 R2).
- **E2E determinism** (R11): `clearTodos` in `beforeEach`; `page.clock.setFixedTime(new Date(2026, 10, 14, 12))` before `goto`; seed via `createTodo(request, …)` for layout tests; the journey uses only the UI (form, checkbox, Delete, header links). Day link locator: `cell(page, date).getByRole('link')`; panel: `page.getByRole('region', { name: /^Todos on / })`.
- **Phone vs desktop assertions**: `isPhoneWidth(page)` = `page.viewportSize()!.width < 600`. Phone: count badge visible with text `N`, cell title list not visible-sized (box ≤ 1px). Desktop: titles visible in cell, count `display:none`.
- **AC5 test** sets 375×812 in every project, then checks `/` (seeded 200-char dated todo) and `/calendar?month=2026-11&day=2026-11-14` (3 todos that day): no horizontal scroll; ≥ 44×44 for checkbox label, Delete, Add, header links, Prev/Next, every in-month day link.

## Complexity Tracking

| Deviation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| F2 test `AC3: a long title wraps inside its cell…` is edited (phone-width branch only) although FR-008 lists only nav tests as editable | Its phone-width half asserts the title is visible inside the cell, which F3 AC2 (clarified: count-only cells at phone size) replaces. Desktop assertions are kept verbatim; the phone branch asserts the same guarantees (no scroll, full title visible and fitting) in the day panel, plus the count | Keeping titles in phone cells violates AC2's clarification; deleting/skipping the test is forbidden; `display:none` titles would force edits to ~8 more F2 tests, so titles are visually hidden instead (R4) |
