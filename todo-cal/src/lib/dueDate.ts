// Canonical due-date rule, shared by the Payload collection (server) and the
// add form (browser). Pure: no Payload or Next imports.
//
// A due date is a calendar date written `YYYY-MM-DD`, with no time and no zone.
// It is never turned into a local-time `Date`, so it can never shift a day.

export const DUE_DATE_MESSAGE = 'Due date must be a valid date (YYYY-MM-DD)'

const ISO_DATE = /^(\d{4})-(\d{2})-(\d{2})$/

/**
 * `undefined`, `null`, `''` and whitespace mean "no due date" (null). Strings are
 * trimmed. Any other type is not a date at all: it is kept as is so that
 * `validateDueDate` rejects it instead of it silently becoming "no due date".
 */
export function normalizeDueDate(value: string | null | undefined): string | null
export function normalizeDueDate(value: unknown): unknown
export function normalizeDueDate(value: unknown): unknown {
  if (value === undefined || value === null) return null
  if (typeof value !== 'string') return value
  const trimmed = value.trim()
  return trimmed === '' ? null : trimmed
}

function isLeapYear(year: number): boolean {
  return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0
}

const DAYS_IN_MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

/** True only for a strict `YYYY-MM-DD` string that names a real Gregorian date. */
export function isRealIsoDate(value: string): boolean {
  const match = ISO_DATE.exec(value)
  if (!match) return false
  const year = Number(match[1])
  const month = Number(match[2])
  const day = Number(match[3])
  if (year < 1 || month < 1 || month > 12 || day < 1) return false
  const max = month === 2 && isLeapYear(year) ? 29 : DAYS_IN_MONTH[month - 1]
  return day <= max
}

/** `true` when the value is "no due date" or a real `YYYY-MM-DD`; otherwise the error message. */
export function validateDueDate(value: unknown): true | string {
  const normalized = normalizeDueDate(value)
  if (normalized === null) return true
  if (typeof normalized !== 'string') return DUE_DATE_MESSAGE
  return isRealIsoDate(normalized) ? true : DUE_DATE_MESSAGE
}
