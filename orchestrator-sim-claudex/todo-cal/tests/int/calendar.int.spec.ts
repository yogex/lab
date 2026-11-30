import { describe, expect, it } from 'vitest'
import { formatMonthParam, monthGrid, monthLabel, parseMonthParam, shiftMonth, todoCountLabel } from '@/lib/calendar'

describe('month grid', () => {
  it('pads a Sunday start with six days from the previous month', () => {
    const weeks = monthGrid({ year: 2026, month: 2 })
    expect(weeks).toHaveLength(5)
    expect(weeks[0]).toEqual([
      { date: '2026-01-26', day: 26, inMonth: false },
      { date: '2026-01-27', day: 27, inMonth: false },
      { date: '2026-01-28', day: 28, inMonth: false },
      { date: '2026-01-29', day: 29, inMonth: false },
      { date: '2026-01-30', day: 30, inMonth: false },
      { date: '2026-01-31', day: 31, inMonth: false },
      { date: '2026-02-01', day: 1, inMonth: true },
    ])
    expect(weeks.at(-1)?.at(-1)).toEqual({ date: '2026-03-01', day: 1, inMonth: false })
  })

  it('includes February 29 only in a leap year', () => {
    expect(monthGrid({ year: 2028, month: 2 }).flat()).toContainEqual({
      date: '2028-02-29', day: 29, inMonth: true,
    })
    expect(monthGrid({ year: 2027, month: 2 }).flat().map(({ date }) => date))
      .not.toContain('2027-02-29')
  })

  it('pads weeks across both ends of a year', () => {
    expect(monthGrid({ year: 2026, month: 1 })[0][0]).toEqual({
      date: '2025-12-29', day: 29, inMonth: false,
    })
    expect(monthGrid({ year: 2026, month: 12 }).at(-1)?.slice(-3)).toEqual([
      { date: '2027-01-01', day: 1, inMonth: false },
      { date: '2027-01-02', day: 2, inMonth: false },
      { date: '2027-01-03', day: 3, inMonth: false },
    ])
  })

  it('starts with day one when the month begins on Monday', () => {
    expect(monthGrid({ year: 2026, month: 6 })[0][0]).toEqual({
      date: '2026-06-01', day: 1, inMonth: true,
    })
  })

  it('uses complete Monday-first weeks throughout the supported range', () => {
    for (let year = 1900; year <= 2100; year++) {
      for (let month = 1; month <= 12; month++) {
        for (const week of monthGrid({ year, month })) {
          expect(week, `${year}-${month}`).toHaveLength(7)
          expect(new Date(`${week[0].date}T00:00:00Z`).getUTCDay()).toBe(1)
        }
      }
    }
  })
})

describe('month parameters', () => {
  it.each([
    ['2026-12', { year: 2026, month: 12 }],
    ['1900-01', { year: 1900, month: 1 }],
    ['2100-12', { year: 2100, month: 12 }],
  ])('parses %s', (value, expected) => {
    expect(parseMonthParam(value)).toEqual(expected)
  })

  it.each([
    'abc', '2026-13', '2026-00', '1899-12', '2101-01', '2026-1', '2026-12-01',
    ' 2026-12', '2026-12\n', '', undefined, ['2026-12'], 42,
  ].map((value) => ({ value })))('rejects $value', ({ value }) => {
    expect(parseMonthParam(value)).toBeNull()
  })

  it('shifts across year boundaries and stops at the supported limits', () => {
    expect(shiftMonth({ year: 2026, month: 12 }, 1)).toEqual({ year: 2027, month: 1 })
    expect(shiftMonth({ year: 2026, month: 1 }, -1)).toEqual({ year: 2025, month: 12 })
    expect(shiftMonth({ year: 1900, month: 1 }, -1)).toBeNull()
    expect(shiftMonth({ year: 2100, month: 12 }, 1)).toBeNull()
  })

  it('formats the URL parameter and the heading', () => {
    expect(formatMonthParam({ year: 2027, month: 1 })).toBe('2027-01')
    expect(monthLabel({ year: 2026, month: 12 })).toBe('December 2026')
  })
})

describe('todo count labels', () => {
  it.each([
    [0, 'No todos'],
    [1, '1 todo'],
    [2, '2 todos'],
    [12, '12 todos'],
  ])('labels %s todos', (count, label) => {
    expect(todoCountLabel(count)).toBe(label)
  })
})
