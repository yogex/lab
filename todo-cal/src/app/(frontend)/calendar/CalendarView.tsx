'use client'

import Link from 'next/link'
import React, { useEffect, useMemo, useRef, useSyncExternalStore } from 'react'

import {
  addMonths,
  buildMonthGrid,
  dayHref,
  dayLabel,
  formatMonth,
  monthLabel,
  monthOf,
  parseMonth,
  parseSelectedDay,
  todayIso,
  type YearMonth,
} from '@/lib/monthGrid'

export type CalendarTodo = { id: number; title: string; completed: boolean; dueDate: string }

type Props = {
  /** Dated todos, sorted by dueDate, then oldest-added first. */
  todos: CalendarTodo[]
  /** The raw `?month=` value; invalid or missing means "the current month". */
  month: string | null
  /** The raw `?day=` value; honoured only for a real date in the shown month. */
  day: string | null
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

export function CalendarView({ todos, month, day: rawDay }: Props) {
  // "Today" comes from the browser's local zone. The server snapshot is null, so
  // the server HTML never marks a day and hydration matches; the browser then
  // re-renders with its own date (research.md R2).
  const today = useSyncExternalStore(subscribeNever, browserToday, serverToday)

  const requested = parseMonth(month)
  const shown: YearMonth | null = requested ?? (today ? monthOf(today) : null)
  const selected = shown ? parseSelectedDay(rawDay, shown) : null
  const panelRef = useRef<HTMLElement>(null)

  // Bring the day panel into view after a day is picked (research.md R7).
  useEffect(() => {
    if (selected) panelRef.current?.scrollIntoView({ block: 'nearest' })
  }, [selected])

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
  const selectedItems = selected ? (byDate.get(selected) ?? []) : []
  // Links use prefetch={false}: these pages are dynamic, and viewport prefetches of ~35 links
  // are aborted on navigation, which WebKit reports as page errors.
  const monthHref = (delta: number) => `/calendar?month=${formatMonth(addMonths(shown, delta))}`

  return (
    <section className="calendar">
      <div className="calendar-header">
        <Link href={monthHref(-1)} prefetch={false} className="calendar-nav" aria-label="Previous month">
          ‹ Prev
        </Link>
        <h2 id="calendar-heading">{monthLabel(shown)}</h2>
        <Link href={monthHref(1)} prefetch={false} className="calendar-nav" aria-label="Next month">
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
                const isSelected = day.date === selected
                const items = byDate.get(day.date) ?? []
                const n = items.length
                const label = dayLabel(day.date) + (n === 1 ? ', 1 todo' : n > 1 ? `, ${n} todos` : '')
                const classes = [isToday && 'is-today', isSelected && 'is-selected'].filter(Boolean).join(' ')
                return (
                  <td
                    key={day.date}
                    data-date={day.date}
                    className={classes || undefined}
                    aria-current={isToday ? 'date' : undefined}
                  >
                    <Link
                      href={dayHref(shown, day.date)}
                      scroll={false}
                      prefetch={false}
                      className="calendar-day-link"
                      aria-label={label}
                      aria-current={isSelected ? 'true' : undefined}
                    >
                      <span className="calendar-day">{day.day}</span>
                      {n > 0 ? (
                        <span className="calendar-count" aria-hidden="true">
                          {n}
                        </span>
                      ) : null}
                      {n > 0 ? (
                        <ul className="calendar-todos">
                          {items.map((todo) => (
                            <li key={todo.id} data-completed={todo.completed ? '' : undefined}>
                              {todo.title}
                              {todo.completed ? <span className="visually-hidden"> (completed)</span> : null}
                            </li>
                          ))}
                        </ul>
                      ) : null}
                    </Link>
                  </td>
                )
              })}
            </tr>
          ))}
        </tbody>
      </table>
      {selected ? (
        <section ref={panelRef} className="day-panel" aria-labelledby="day-panel-heading">
          <h3 id="day-panel-heading">Todos on {dayLabel(selected)}</h3>
          {selectedItems.length > 0 ? (
            <ul className="day-panel-list">
              {selectedItems.map((todo) => (
                <li key={todo.id} data-completed={todo.completed ? '' : undefined}>
                  {todo.title}
                  {todo.completed ? <span className="visually-hidden"> (completed)</span> : null}
                </li>
              ))}
            </ul>
          ) : (
            <p className="day-panel-empty">No todos on this day.</p>
          )}
        </section>
      ) : null}
    </section>
  )
}
