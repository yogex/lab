'use client'

import Link from 'next/link'
import React, { useMemo, useSyncExternalStore } from 'react'

import {
  addMonths,
  buildMonthGrid,
  formatMonth,
  monthLabel, monthOf,
  parseMonth,
  todayIso,
  type YearMonth,
} from '@/lib/monthGrid'

export type CalendarTodo = { id: number; title: string; completed: boolean; dueDate: string }

type Props = {
  /** Dated todos, sorted by dueDate, then oldest-added first. */
  todos: CalendarTodo[]
  /** The raw `?month=` value; invalid or missing means "the current month". */
  month: string | null
}

const WEEKDAYS = [
  ['Mon', 'Monday'],
  ['Tue', 'Tuesday'],
  ['Wed', 'Wednesday'],
  ['Thu', 'Thursday'],
  ['Fri', 'Friday'],
  ['Sat', 'Saturday'],
  ['Sun', 'Sunday'],
] as const

const subscribeNever = () => () => {}
const browserToday = () => todayIso(new Date())
const serverToday = () => null

export function CalendarView({ todos, month }: Props) {
  // "Today" comes from the browser's local zone. The server snapshot is null, so
  // the server HTML never marks a day and hydration matches; the browser then
  // re-renders with its own date (research.md R2).
  const today = useSyncExternalStore(subscribeNever, browserToday, serverToday)

  const requested = parseMonth(month)
  const shown: YearMonth | null = requested ?? (today ? monthOf(today) : null)

  const byDate = useMemo(() => {
    const map = new Map<string, CalendarTodo[]>()
    for (const todo of todos) {
      const list = map.get(todo.dueDate)
      if (list) list.push(todo)
      else map.set(todo.dueDate, [todo])
    }
    return map
  }, [todos])

  if (!shown) {
    return <p className="calendar-loading">Loading calendar…</p>
  }

  const weeks = buildMonthGrid(shown)
  const monthHref = (delta: number) => `/calendar?month=${formatMonth(addMonths(shown, delta))}`

  return (
    <section className="calendar">
      <div className="calendar-header">
        <Link href={monthHref(-1)} className="calendar-nav" aria-label="Previous month">
          ‹ Prev
        </Link>
        <h2 id="calendar-heading">{monthLabel(shown)}</h2>
        <Link href={monthHref(1)} className="calendar-nav" aria-label="Next month">
          Next ›
        </Link>
      </div>
      <table className="calendar-grid" aria-labelledby="calendar-heading">
        <thead>
          <tr>
            {WEEKDAYS.map(([short, full]) => (
              <th key={short} scope="col" abbr={full} title={full}>
                {short}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {weeks.map((week) => (
            <tr key={week[0].date}>
              {week.map((day) => {
                if (!day.inMonth) {
                  return (
                    <td key={day.date} data-date={day.date} data-outside="">
                      <span className="calendar-day">{day.day}</span>
                    </td>
                  )
                }
                const isToday = day.date === today
                const items = byDate.get(day.date) ?? []
                return (
                  <td
                    key={day.date}
                    data-date={day.date}
                    className={isToday ? 'is-today' : undefined}
                    aria-current={isToday ? 'date' : undefined}
                  >
                    <span className="calendar-day">{day.day}</span>
                    {items.length > 0 ? (
                      <ul className="calendar-todos">
                        {items.map((todo) => (
                          <li key={todo.id} data-completed={todo.completed ? '' : undefined}>
                            {todo.title}
                            {todo.completed ? <span className="visually-hidden"> (completed)</span> : null}
                          </li>
                        ))}
                      </ul>
                    ) : null}
                  </td>
                )
              })}
            </tr>
          ))}
        </tbody>
      </table>
    </section>
  )
}
