export type YearMonth = { year: number; month: number }
export type GridDay = { date: string; day: number; inMonth: boolean }

export const MIN_YEAR = 1900
export const MAX_YEAR = 2100

const daysInWeek = 7
const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
]

export function parseMonthParam(value: unknown): YearMonth | null {
  if (typeof value !== 'string' || value.length !== 7 || !/^\d{4}-(0[1-9]|1[0-2])$/.test(value)) {
    return null
  }

  const [year, month] = value.split('-').map(Number)
  return year >= MIN_YEAR && year <= MAX_YEAR ? { year, month } : null
}

export function formatMonthParam({ year, month }: YearMonth): string {
  return `${year}-${String(month).padStart(2, '0')}`
}

export function shiftMonth({ year, month }: YearMonth, delta: -1 | 1): YearMonth | null {
  const shifted = new Date(Date.UTC(year, month - 1 + delta, 1))
  const shiftedYear = shifted.getUTCFullYear()
  if (shiftedYear < MIN_YEAR || shiftedYear > MAX_YEAR) return null

  return { year: shiftedYear, month: shifted.getUTCMonth() + 1 }
}

export function monthGrid({ year, month }: YearMonth): GridDay[][] {
  const firstDay = new Date(Date.UTC(year, month - 1, 1))
  const leadingDays = (firstDay.getUTCDay() + 6) % daysInWeek
  const daysInMonth = new Date(Date.UTC(year, month, 0)).getUTCDate()
  const weekCount = Math.ceil((leadingDays + daysInMonth) / daysInWeek)

  return Array.from({ length: weekCount }, (_, week) =>
    Array.from({ length: daysInWeek }, (_, weekday) => {
      const offset = 1 - leadingDays + week * daysInWeek + weekday
      const date = new Date(Date.UTC(year, month - 1, offset))
      return {
        date: date.toISOString().slice(0, 10),
        day: date.getUTCDate(),
        inMonth: date.getUTCMonth() === month - 1,
      }
    }),
  )
}

export function monthLabel({ year, month }: YearMonth): string {
  return `${monthNames[month - 1]} ${year}`
}

export function todoCountLabel(count: number): string {
  if (count === 0) return 'No todos'
  if (count === 1) return '1 todo'
  return `${count} todos`
}
