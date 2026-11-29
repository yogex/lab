// Pure month-grid logic for the calendar. No React, Payload or Next imports.
// All calendar arithmetic uses Date.UTC / getUTC*, so the result never depends
// on the process time zone. Only `todayIso` reads the local date, on purpose.

import { isRealIsoDate } from './dueDate'

export type YearMonth = { year: number; month: number /* 1–12 */ }

export type CalendarDay = { date: string /* YYYY-MM-DD */; day: number; inMonth: boolean }

const MONTH_NAMES = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
]

const MONTH_PARAM = /^(\d{4})-(0[1-9]|1[0-2])$/

/** Parse a `YYYY-MM` URL value. Anything else (including arrays) gives `null`. */
export function parseMonth(param: unknown): YearMonth | null {
  if (typeof param !== 'string') return null
  const match = MONTH_PARAM.exec(param)
  if (!match) return null
  const year = Number(match[1])
  if (year < 1) return null
  return { year, month: Number(match[2]) }
}

const pad = (n: number, width: number) => String(n).padStart(width, '0')

export function formatMonth({ year, month }: YearMonth): string {
  return `${pad(year, 4)}-${pad(month, 2)}`
}

export function addMonths({ year, month }: YearMonth, delta: number): YearMonth {
  const index = year * 12 + (month - 1) + delta
  return { year: Math.floor(index / 12), month: (((index % 12) + 12) % 12) + 1 }
}

export function toIsoDate(year: number, month: number, day: number): string {
  return `${pad(year, 4)}-${pad(month, 2)}-${pad(day, 2)}`
}

/** The month a `YYYY-MM-DD` date belongs to. */
export function monthOf(isoDate: string): YearMonth {
  return { year: Number(isoDate.slice(0, 4)), month: Number(isoDate.slice(5, 7)) }
}

/** English label, e.g. `December 2026` (locale-independent). */
export function monthLabel({ year, month }: YearMonth): string {
  return `${MONTH_NAMES[month - 1]} ${year}`
}

/** Today's date in the zone of `date` (the browser's local zone), as `YYYY-MM-DD`. */
export function todayIso(date: Date): string {
  return toIsoDate(date.getFullYear(), date.getMonth() + 1, date.getDate())
}

const DAY_MS = 24 * 60 * 60 * 1000

function utcDate(year: number, month: number, day: number): Date {
  const d = new Date(Date.UTC(year, month - 1, day))
  // Date.UTC maps years 0–99 to 1900–1999; put the real year back.
  if (year >= 0 && year < 100) d.setUTCFullYear(year, month - 1, day)
  return d
}

/**
 * Monday-first weeks covering `ym`: from the Monday on or before the 1st to the
 * Sunday on or after the last day. Always 4–6 weeks of exactly 7 days.
 */
export function buildMonthGrid({ year, month }: YearMonth): CalendarDay[][] {
  const first = utcDate(year, month, 1)
  const daysInMonth = utcDate(year, month + 1, 0).getUTCDate()
  const leading = (first.getUTCDay() + 6) % 7 // Mon = 0 … Sun = 6
  const total = Math.ceil((leading + daysInMonth) / 7) * 7

  const weeks: CalendarDay[][] = []
  const startMs = first.getTime() - leading * DAY_MS
  for (let i = 0; i < total; i++) {
    const d = new Date(startMs + i * DAY_MS)
    const y = d.getUTCFullYear()
    const m = d.getUTCMonth() + 1
    const day = d.getUTCDate()
    if (i % 7 === 0) weeks.push([])
    weeks[weeks.length - 1].push({ date: toIsoDate(y, m, day), day, inMonth: y === year && m === month })
  }
  return weeks
}

/** English day label, e.g. `14 November 2026` (parsed from the string, zone-independent). */
export function dayLabel(iso: string): string {
  const { year, month } = monthOf(iso)
  return `${Number(iso.slice(8, 10))} ${MONTH_NAMES[month - 1]} ${year}`
}

/** Link that selects `iso` while showing `shown`, e.g. `/calendar?month=2026-11&day=2026-11-14`. */
export function dayHref(shown: YearMonth, iso: string): string {
  return `/calendar?month=${formatMonth(shown)}&day=${iso}`
}

/**
 * The selected day from a raw `?day=` value: a real `YYYY-MM-DD` inside the shown
 * month, else `null`. For an array only the first value is checked.
 */
export function parseSelectedDay(raw: unknown, shown: YearMonth): string | null {
  const value = Array.isArray(raw) ? raw[0] : raw
  if (typeof value !== 'string' || !isRealIsoDate(value)) return null
  const { year, month } = monthOf(value)
  return year === shown.year && month === shown.month ? value : null
}
