import { afterEach, describe, expect, test } from 'vitest'

import { dayHref, dayLabel, parseSelectedDay } from '@/lib/monthGrid'

// F3 AC2: day selection helpers (data-model.md "View state", research.md R6/R8).
const NOV_2026 = { year: 2026, month: 11 }

describe('F3 day panel helpers', () => {
  const originalTz = process.env.TZ
  afterEach(() => {
    if (originalTz === undefined) delete process.env.TZ
    else process.env.TZ = originalTz
  })

  test('AC2: parseSelectedDay accepts 2026-11-14 when November 2026 is shown', () => {
    expect(parseSelectedDay('2026-11-14', NOV_2026)).toBe('2026-11-14')
    expect(parseSelectedDay('2026-11-01', NOV_2026)).toBe('2026-11-01')
    expect(parseSelectedDay('2026-11-30', NOV_2026)).toBe('2026-11-30')
  })

  test('AC2: parseSelectedDay rejects a day in another month (2026-12-01 when November is shown)', () => {
    expect(parseSelectedDay('2026-12-01', NOV_2026)).toBeNull()
    expect(parseSelectedDay('2026-10-31', NOV_2026)).toBeNull()
    expect(parseSelectedDay('2025-11-14', NOV_2026)).toBeNull()
  })

  test("AC2: parseSelectedDay rejects 2026-02-30, 2026-11-31, abc, '', undefined and 2026-11-1", () => {
    expect(parseSelectedDay('2026-02-30', { year: 2026, month: 2 })).toBeNull()
    for (const raw of ['2026-11-31', 'abc', '', undefined, null, '2026-11-1', ' 2026-11-14', 20261114]) {
      expect(parseSelectedDay(raw, NOV_2026)).toBeNull()
    }
  })

  test('AC2: parseSelectedDay checks only the first value of an array', () => {
    expect(parseSelectedDay(['2026-11-14', '2026-11-15'], NOV_2026)).toBe('2026-11-14')
    expect(parseSelectedDay(['abc', '2026-11-15'], NOV_2026)).toBeNull()
    expect(parseSelectedDay([], NOV_2026)).toBeNull()
  })

  test('AC2: dayLabel gives "14 November 2026" and "1 January 2027" (no leading zero)', () => {
    expect(dayLabel('2026-11-14')).toBe('14 November 2026')
    expect(dayLabel('2027-01-01')).toBe('1 January 2027')
  })

  test('AC2: dayLabel is the same when process.env.TZ is changed', () => {
    for (const tz of ['UTC', 'America/Los_Angeles', 'Pacific/Kiritimati']) {
      process.env.TZ = tz
      expect(dayLabel('2026-11-14')).toBe('14 November 2026')
      expect(dayLabel('2027-01-01')).toBe('1 January 2027')
    }
  })

  test('AC2: dayHref gives /calendar?month=2026-11&day=2026-11-14', () => {
    expect(dayHref(NOV_2026, '2026-11-14')).toBe('/calendar?month=2026-11&day=2026-11-14')
    expect(dayHref({ year: 2027, month: 1 }, '2027-01-05')).toBe('/calendar?month=2027-01&day=2027-01-05')
  })
})
