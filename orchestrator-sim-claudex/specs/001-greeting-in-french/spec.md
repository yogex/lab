# Feature Specification: Greeting in French

**Feature Branch**: `n/a` (no branch created)

**Created**: 2026-11-29

**Status**: Draft

**Input**: User description: "F0a: greeting in French. The greet endpoint can answer in French as well as English."

**App folder**: `harness/fixture`

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Get a greeting in French (Priority: P1)

A caller of the greet endpoint asks for a French greeting by naming the language, and receives the greeting in French.

**Why this priority**: This is the whole feature.

**Independent Test**: Request the greeting with a name and `lang=fr`; the response is the French greeting.

**Acceptance Scenarios**:

1. **Given** the greet endpoint, **When** a caller requests `GET /greet?name=Ada&lang=fr`, **Then** it returns "Bonjour, Ada!". (AC1)

---

### User Story 2 - English stays the default (Priority: P1)

Existing callers who send no language keep getting English, and callers who send an unsupported language also get English.

**Why this priority**: Protects current behaviour and defines safe fallback.

**Independent Test**: Request with no `lang`, then with an unknown `lang`; both return the English greeting.

**Acceptance Scenarios**:

1. **Given** the greet endpoint, **When** a caller requests `GET /greet?name=Ada` (no lang), **Then** it still returns "Hello, Ada!". (AC2)
2. **Given** the greet endpoint, **When** a caller requests a greeting with an unknown `lang`, **Then** it falls back to English. (AC3)

### Edge Cases

- `lang` is present but empty: treated as unknown, so English.
- `lang` is an unknown value (e.g. `xx`): English greeting, not an error.
- Letter case of `lang` (e.g. `FR`): see Assumptions.

## Requirements *(mandatory)*

### Acceptance Criteria (verbatim from the brief)

- **AC1**: GET /greet?name=Ada&lang=fr returns "Bonjour, Ada!".
- **AC2**: GET /greet?name=Ada (no lang) still returns "Hello, Ada!".
- **AC3**: An unknown lang falls back to English.

### Functional Requirements

- **FR-001**: The greet endpoint MUST return "Bonjour, <name>!" when `lang=fr` (AC1).
- **FR-002**: The greet endpoint MUST return "Hello, <name>!" when `lang` is absent (AC2).
- **FR-003**: The greet endpoint MUST return the English greeting, without error, when `lang` is not a supported language (AC3).
- **FR-004**: Only English and French are supported; other languages are out of scope.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A request for French returns exactly "Bonjour, Ada!" for name Ada.
- **SC-002**: 100% of requests without `lang` return the same English greeting as before the change.
- **SC-003**: 100% of requests with an unsupported `lang` return the English greeting and no error.

## Assumptions

- `lang` values are matched exactly as lowercase `fr`; other casing counts as unknown and falls back to English (the brief only specifies `fr`).
- Risk tier is normal; no data, schema or access changes.
- Out of scope: any language other than English and French.
