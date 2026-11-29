import { afterEach, describe, expect, test } from 'vitest'

import {
  addMonths,
  buildMonthGrid,
  formatMonth,
  monthLabel,
  monthOf,
  parseMonth,
  toIsoDate,
  todayIso,
  type CalendarDay,
} from '@/lib/monthGrid'

const flat = (weeks: CalendarDay[][]) => weeks.flat()
const inMonthCount = (weeks: CalendarDay[][]) => flat(weeks).filter((d) => d.inMonth).length

// Weekday of an ISO date (0 = Monday … 6 = Sunday), computed in UTC.
function weekdayMon0(iso: string): number {
  const [y, m, d] = iso.split('-').map(Number)
  return (new Date(Date.UTC(y, m - 1, d)).getUTCDay() + 6) % 7
}

function nextIso(iso: string): string {
  const [y, m, d] = iso.split('-').map(Number)
  const t = new Date(Date.UTC(y, m - 1, d + 1))
  return toIsoDate(t.getUTCFullYear(), t.getUTCMonth() + 1, t.getUTCDate())
}

describe('month grid', () => {
  const originalTz = process.env.TZ
  afterEach(() => {
    if (originalTz === undefined) delete process.env.TZ
    else process.env.TZ = originalTz
  })

  test('AC6: November 2026 starts on a Sunday and has 6 leading October days and 6 weeks', () => {
    const weeks = buildMonthGrid({ year: 2026, month: 11 })
    expect(weeks).toHaveLength(6)
    const leading = weeks[0].filter((d) => !d.inMonth)
    expect(leading.map((d) => d.date)).toEqual([
      '2026-10-26',
      '2026-10-27',
      '2026-10-28',
      '2026-10-29',
      '2026-10-30',
      '2026-10-31',
    ])
    expect(weeks[0][6]).toEqual({ date: '2026-11-01', day: 1, inMonth: true })
  })

  test('AC6: February 2027 starts on a Monday and fits in exactly 4 weeks with no adjacent-month days', () => {
    const weeks = buildMonthGrid({ year: 2027, month: 2 })
    expect(weeks).toHaveLength(4)
    expect(flat(weeks).every((d) => d.inMonth)).toBe(true)
    expect(weeks[0][0].date).toBe('2027-02-01')
    expect(weeks[3][6].date).toBe('2027-02-28')
  })

  test('AC6: February 2028 (leap) has 29 in-month days', () => {
    expect(inMonthCount(buildMonthGrid({ year: 2028, month: 2 }))).toBe(29)
  })

  test('AC6: February 2026 and February 2100 have 28 in-month days', () => {
    expect(inMonthCount(buildMonthGrid({ year: 2026, month: 2 }))).toBe(28)
    expect(inMonthCount(buildMonthGrid({ year: 2100, month: 2 }))).toBe(28)
  })

  test('AC6: December 2026 trailing days roll over to 2027-01-01…', () => {
    const weeks = buildMonthGrid({ year: 2026, month: 12 })
    const trailing = weeks[weeks.length - 1].filter((d) => !d.inMonth)
    expect(trailing.map((d) => d.date)).toEqual(['2027-01-01', '2027-01-02', '2027-01-03'])
    expect(trailing.map((d) => d.day)).toEqual([1, 2, 3])
  })

  test('AC6: every week has 7 consecutive days Monday to Sunday with no gaps or repeats', () => {
    for (let month = 1; month <= 12; month++) {
      const weeks = buildMonthGrid({ year: 2026, month })
      for (const week of weeks) {
        expect(week).toHaveLength(7)
        week.forEach((d, i) => expect(weekdayMon0(d.date)).toBe(i))
      }
      const days = flat(weeks)
      for (let i = 1; i < days.length; i++) expect(days[i].date).toBe(nextIso(days[i - 1].date))
      expect(new Set(days.map((d) => d.date)).size).toBe(days.length)
    }
  })

  test('AC6: first day is the Monday on or before the 1st and last day is the Sunday on or after the last day', () => {
    for (const ym of [
      { year: 2026, month: 11 },
      { year: 2026, month: 12 },
      { year: 2027, month: 2 },
      { year: 2028, month: 2 },
      { year: 2026, month: 3 },
    ]) {
      const days = flat(buildMonthGrid(ym))
      const first = toIsoDate(ym.year, ym.month, 1)
      const lastDay = new Date(Date.UTC(ym.year, ym.month, 0)).getUTCDate()
      const last = toIsoDate(ym.year, ym.month, lastDay)
      expect(weekdayMon0(days[0].date)).toBe(0)
      expect(days[0].date <= first).toBe(true)
      expect(days.slice(0, 7).some((d) => d.date === first)).toBe(true)
      expect(weekdayMon0(days[days.length - 1].date)).toBe(6)
      expect(days[days.length - 1].date >= last).toBe(true)
      expect(days.slice(-7).some((d) => d.date === last)).toBe(true)
    }
  })

  test('AC6: in-month day count equals the days in the month for all 12 months of 2026', () => {
    const expected = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    expected.forEach((n, i) => {
      const weeks = buildMonthGrid({ year: 2026, month: i + 1 })
      expect(inMonthCount(weeks)).toBe(n)
      expect(weeks.length).toBeGreaterThanOrEqual(4)
      expect(weeks.length).toBeLessThanOrEqual(6)
      expect(flat(weeks).filter((d) => d.inMonth).map((d) => d.day)).toEqual(
        Array.from({ length: n }, (_, k) => k + 1),
      )
    })
  })

  test('AC6: grid is the same when process.env.TZ is changed', () => {
    process.env.TZ = 'UTC'
    const base = [11, 12, 2, 3, 10].map((month) => buildMonthGrid({ year: 2026, month }))
    for (const tz of ['America/Los_Angeles', 'Pacific/Kiritimati', 'Pacific/Pago_Pago', 'Europe/Berlin']) {
      process.env.TZ = tz
      const again = [11, 12, 2, 3, 10].map((month) => buildMonthGrid({ year: 2026, month }))
      expect(again, tz).toEqual(base)
    }
  })

  test('AC4: addMonths rolls 2026-12 +1 to 2027-01 and 2027-01 −1 to 2026-12', () => {
    expect(addMonths({ year: 2026, month: 12 }, 1)).toEqual({ year: 2027, month: 1 })
    expect(addMonths({ year: 2027, month: 1 }, -1)).toEqual({ year: 2026, month: 12 })
    expect(addMonths({ year: 2026, month: 11 }, 1)).toEqual({ year: 2026, month: 12 })
    expect(addMonths({ year: 2026, month: 11 }, -1)).toEqual({ year: 2026, month: 10 })
  })

  test("AC4: parseMonth accepts 2026-12 and rejects 2026-13, 2026-00, 2026-1, abc, '', undefined and arrays", () => {
    expect(parseMonth('2026-12')).toEqual({ year: 2026, month: 12 })
    expect(parseMonth('2027-01')).toEqual({ year: 2027, month: 1 })
    for (const bad of ['2026-13', '2026-00', '2026-1', 'abc', '', ' 2026-12', '0000-01', undefined, null, 202612, ['2026-12']]) {
      expect(parseMonth(bad), String(bad)).toBeNull()
    }
  })

  test('AC4: formatMonth pads to YYYY-MM', () => {
    expect(formatMonth({ year: 2027, month: 1 })).toBe('2027-01')
    expect(formatMonth({ year: 2026, month: 12 })).toBe('2026-12')
    expect(formatMonth({ year: 987, month: 3 })).toBe('0987-03')
  })

  test('AC3: monthLabel gives "December 2026"', () => {
    expect(monthLabel({ year: 2026, month: 12 })).toBe('December 2026')
    expect(monthLabel({ year: 2027, month: 1 })).toBe('January 2027')
  })

  test('AC3: toIsoDate pads and monthOf reads the month of a date', () => {
    expect(toIsoDate(2026, 1, 5)).toBe('2026-01-05')
    expect(monthOf('2026-11-14')).toEqual({ year: 2026, month: 11 })
  })

  test("AC5: todayIso builds YYYY-MM-DD from a Date's local year/month/day", () => {
    expect(todayIso(new Date(2026, 10, 14, 12))).toBe('2026-11-14')
    expect(todayIso(new Date(2026, 0, 5, 0, 1))).toBe('2026-01-05')
    expect(todayIso(new Date(2026, 11, 31, 23, 59))).toBe('2026-12-31')
  })
})
