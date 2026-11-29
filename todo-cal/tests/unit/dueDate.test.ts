import { describe, expect, test } from 'vitest'

import { DUE_DATE_MESSAGE, isRealIsoDate, normalizeDueDate, validateDueDate } from '@/lib/dueDate'

describe('due date rule', () => {
  test('AC1: the message is "Due date must be a valid date (YYYY-MM-DD)"', () => {
    expect(DUE_DATE_MESSAGE).toBe('Due date must be a valid date (YYYY-MM-DD)')
  })

  test("AC1: null, undefined, '' and whitespace normalise to null (no due date)", () => {
    expect(normalizeDueDate(null)).toBeNull()
    expect(normalizeDueDate(undefined)).toBeNull()
    expect(normalizeDueDate('')).toBeNull()
    expect(normalizeDueDate('   ')).toBeNull()
    expect(normalizeDueDate('\t\n')).toBeNull()
    expect(validateDueDate(null)).toBe(true)
    expect(validateDueDate(undefined)).toBe(true)
    expect(validateDueDate('')).toBe(true)
  })

  test('AC1: strings are trimmed when normalised', () => {
    expect(normalizeDueDate(' 2026-12-01 ')).toBe('2026-12-01')
  })

  test('AC1: a real date 2026-12-01 is accepted', () => {
    expect(isRealIsoDate('2026-12-01')).toBe(true)
    expect(validateDueDate('2026-12-01')).toBe(true)
    expect(validateDueDate('2026-01-31')).toBe(true)
    expect(validateDueDate('2026-12-31')).toBe(true)
  })

  test('AC1: 2028-02-29 (leap year) is accepted', () => {
    expect(validateDueDate('2028-02-29')).toBe(true)
    expect(validateDueDate('2000-02-29')).toBe(true)
  })

  test('AC1: 2026-02-29 and 2026-02-30 are rejected', () => {
    expect(validateDueDate('2026-02-29')).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate('2026-02-30')).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate('2026-04-31')).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate('2026-01-00')).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate('2026-01-32')).toBe(DUE_DATE_MESSAGE)
  })

  test('AC1: 2026-13-01, 2026-1-5, 12/01/2026 and a full timestamp are rejected with "Due date must be a valid date (YYYY-MM-DD)"', () => {
    for (const bad of ['2026-13-01', '2026-00-10', '2026-1-5', '12/01/2026', '2026-12-01T00:00:00Z', 'abc']) {
      expect(validateDueDate(bad), bad).toBe('Due date must be a valid date (YYYY-MM-DD)')
      expect(isRealIsoDate(bad), bad).toBe(false)
    }
  })

  test('AC1: a non-string (42) is rejected', () => {
    expect(validateDueDate(42)).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate({})).toBe(DUE_DATE_MESSAGE)
    expect(validateDueDate(true)).toBe(DUE_DATE_MESSAGE)
  })

  test('AC1: 2100-02-29 is rejected (century non-leap)', () => {
    expect(validateDueDate('2100-02-29')).toBe(DUE_DATE_MESSAGE)
  })
})

describe('due date normalisation of non-strings', () => {
  test('AC1: a non-string is kept as is by normalizeDueDate so validation rejects it', () => {
    expect(normalizeDueDate(42 as unknown)).toBe(42)
    expect(validateDueDate(normalizeDueDate(42 as unknown))).toBe(DUE_DATE_MESSAGE)
  })
})
