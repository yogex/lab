export type DueDateResult = { ok: true; value: string | null } | { ok: false; error: string }

export function validateDueDate(input: unknown): DueDateResult {
  if (input === undefined || input === null || input === '') return { ok: true, value: null }

  if (typeof input === 'string' && input.length === 10 && /^\d{4}-\d{2}-\d{2}$/.test(input)) {
    const [year, month, day] = input.split('-').map(Number)
    // setUTCFullYear avoids Date.UTC interpreting years 1–99 as 1901–1999.
    const date = new Date(0)
    date.setUTCFullYear(year, month - 1, day)
    if (year > 0 && date.toISOString().slice(0, 10) === input) {
      return { ok: true, value: input }
    }
  }

  return { ok: false, error: 'Due date must be a valid date.' }
}
