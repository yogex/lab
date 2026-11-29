# Greeting in French Implementation Plan

**Goal:** `GET /greet` answers "Bonjour, <name>!" for `lang=fr` and keeps answering in English for no `lang` or any other `lang`.

**Architecture:** `greet(name, lang)` in `src/greet.mjs` picks a greeting from a fixed table of two languages and falls back to English. The server passes the `lang` query parameter straight through. No new files, dependencies, schema or UI.

**Tech Stack:** Node ESM (`.mjs`), `node:test`, `node:http`, no dependencies, npm scripts.

**Spec:** `specs/001-greeting-in-french/spec.md` (no `decisions.md` exists). App folder: `harness/fixture`; all paths and commands below are relative to it and come from its `claudex.json` (`npm run -s typecheck | lint | test:unit | build | test:e2e`). The app has no UI, so there are no Playwright tests; end-to-end tests are HTTP tests in `test/e2e/server.test.mjs`. There is no schema change, so no migration task.

## Global Constraints

- Only English and French are supported (FR-001..FR-004); no other language.
- French greeting is exactly `Bonjour, <name>!`; English is exactly `Hello, <name>!`.
- `lang` matches only exactly lowercase `fr`; everything else (absent, empty, `FR`, `xx`) gives English with status 200, never an error.
- Behavior without `lang` is byte-identical to today (SC-002), including the `world` default for a missing name.
- No dependencies, no network, no `console.log`, `debugger` or `.only` (lint rejects them). Never skip or weaken existing tests.

## Review Focus

1. `lang=constructor`, `lang=__proto__`, `lang=toString`: must give English, not a crash or `undefined` (table lookup must not read the prototype). Pinned in Task 1.
2. `lang=fr` with no `name`: `Bonjour, world!` (same default name as English). Pinned in Task 2.
3. `lang=FR` and `lang=%20fr` (uppercase, padded): English per the Assumptions. Pinned in Task 1 and Task 2.
4. Repeated `lang=fr&lang=en`: first value wins (`URLSearchParams.get`), so French; must not error. Pinned in Task 2.
5. Non-ASCII name with French (`name=%C3%89lodie`): returned as `Bonjour, Élodie!` with status 200. Pinned in Task 2.

---

### Task 1: Language-aware `greet` (AC1, AC2, AC3)

**Files:**
- Modify: `src/greet.mjs`
- Test: `test/unit/greet.test.mjs`

**Interfaces:**
- Consumes: nothing.
- Produces: `greet(name: string, lang?: string | null): string` exported from `src/greet.mjs`. Task 2 calls it as `greet(name, lang)`.

- [ ] **Step 1: Add failing tests** to `test/unit/greet.test.mjs` (keep the existing test):
  - `greet says bonjour in French` (AC1): `greet('Ada', 'fr') === 'Bonjour, Ada!'`
  - `greet defaults to English without lang` (AC2): `greet('Ada') === 'Hello, Ada!'` and `greet('Ada', null) === 'Hello, Ada!'`
  - `greet falls back to English for unknown lang` (AC3): for each of `'xx'`, `''`, `'FR'`, `' fr'`, `'en'` the result is `'Hello, Ada!'`
  - `greet ignores inherited object keys as lang` (AC3): for each of `'constructor'`, `'__proto__'`, `'toString'`, `'hasOwnProperty'` the result is `'Hello, Ada!'`
- [ ] **Step 2: Run** `npm run -s test:unit`. Expected: the French test and the prototype-key tests FAIL; the rest pass.
- [ ] **Step 3: Implement** `greet(name, lang)` in `src/greet.mjs`: a module-level `Map` of `fr` → `Bonjour`, `en` → `Hello`; look up `lang` with `Map.get` (no plain-object lookup), default to `Hello`; return `` `${word}, ${name}!` ``.
- [ ] **Step 4: Run** `npm run -s typecheck && npm run -s lint && npm run -s test:unit`. Expected: all PASS.
- [ ] **Step 5: Commit** `git add src/greet.mjs test/unit/greet.test.mjs && git commit -m "feat: greet supports French"`

### Task 2: `/greet` passes `lang` through (AC1, AC2, AC3)

**Files:**
- Modify: `src/server.mjs`
- Test: `test/e2e/server.test.mjs`

**Interfaces:**
- Consumes: `greet(name: string, lang?: string | null): string` from Task 1.
- Produces: `GET /greet?name=<n>&lang=<l>` responding 200 `text/plain`.

- [ ] **Step 1: Add failing tests** to `test/e2e/server.test.mjs` (keep the existing test). Each starts the server with `start()`, fetches, asserts status 200 and body, and closes the server (use `try/finally`). Add a small helper `get(path)` in the test file to avoid repetition.
  - `GET /greet?name=Ada&lang=fr` → `Bonjour, Ada!` (AC1)
  - `GET /greet?name=Ada` → `Hello, Ada!` (AC2)
  - `GET /greet?name=Ada&lang=xx` → `Hello, Ada!`; also `lang=` (empty) and `lang=FR` and `lang=%20fr` → `Hello, Ada!` (AC3)
  - `GET /greet?lang=fr` → `Bonjour, world!`
  - `GET /greet?name=Ada&lang=fr&lang=en` → `Bonjour, Ada!`
  - `GET /greet?name=%C3%89lodie&lang=fr` → `Bonjour, Élodie!`
  - `GET /greet?name=Ada&lang=__proto__` → `Hello, Ada!`
- [ ] **Step 2: Run** `npm run -s test:e2e`. Expected: the French tests FAIL (server ignores `lang`).
- [ ] **Step 3: Modify** the `/greet` handler in `src/server.mjs` to call `greet(url.searchParams.get('name') || 'world', url.searchParams.get('lang'))`. Nothing else changes.
- [ ] **Step 4: Run** the full set: `npm run -s typecheck && npm run -s lint && npm run -s test:unit && npm run -s build && npm run -s test:e2e`. Expected: all PASS. Then run `node --test 'test/e2e/*.test.mjs'` three times; all must pass every time (no flakiness).
- [ ] **Step 5: Commit** `git add src/server.mjs test/e2e/server.test.mjs && git commit -m "feat: /greet accepts lang=fr"`

---

## Self-Review

- Coverage: FR-001/AC1 → Tasks 1, 2; FR-002/AC2 → Tasks 1, 2; FR-003/AC3 → Tasks 1, 2; FR-004 → table holds only `en` and `fr`.
- Signatures consistent: `greet(name, lang)` in both tasks.
- No UI, no schema: no Playwright, no migration.
