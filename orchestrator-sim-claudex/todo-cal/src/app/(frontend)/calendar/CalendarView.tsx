'use client'

import Link from 'next/link'
import { useRouter } from 'next/navigation'
import { useEffect, useState } from 'react'
import {
  formatMonthParam,
  monthLabel,
  shiftMonth,
  todoCountLabel,
  type GridDay,
  type YearMonth,
} from '@/lib/calendar'
import { SignOutButton } from '../SignOutButton'

export type CalendarTodo = { id: number; title: string; completed: boolean }

interface CalendarViewProps {
  ym: YearMonth | null
  weeks?: GridDay[][]
  todosByDate?: Record<string, CalendarTodo[]>
}

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']

function localDay() {
  const now = new Date()
  const month = formatMonthParam({ year: now.getFullYear(), month: now.getMonth() + 1 })
  return { month, date: `${month}-${String(now.getDate()).padStart(2, '0')}` }
}

function monthHref(month: string) {
  return `/calendar?month=${month}`
}

function dayLabel({ date, day }: GridDay) {
  const [year, month] = date.split('-').map(Number)
  return `${day} ${monthLabel({ year, month })}`
}

function CalendarTodoList({ todos }: { todos: CalendarTodo[] }) {
  return (
    <ul role="list">
      {todos.map(({ id, title, completed }) => (
        <li key={id}>{completed ? <s className="done">{title}</s> : title}</li>
      ))}
    </ul>
  )
}

export function CalendarView({ ym, weeks, todosByDate }: CalendarViewProps) {
  const router = useRouter()
  const [today, setToday] = useState<string>()
  const [selectedDate, setSelectedDate] = useState<string>()
  const needsCurrentMonth = ym === null

  useEffect(() => {
    const frame = requestAnimationFrame(() => {
      const { date, month } = localDay()
      setToday(date)
      if (needsCurrentMonth) router.replace(monthHref(month))
    })
    return () => cancelAnimationFrame(frame)
  }, [needsCurrentMonth, router])

  function goToToday() {
    const { date, month } = localDay()
    setToday(date)
    router.push(monthHref(month))
  }

  const previous = ym && shiftMonth(ym, -1)
  const next = ym && shiftMonth(ym, 1)
  const selectedDay = selectedDate && weeks?.flat().find(({ date }) => date === selectedDate)
  const selectedTodos = selectedDay ? todosByDate?.[selectedDay.date] : undefined
  const panelLabel = selectedDay ? `Todos for ${dayLabel(selectedDay)}` : undefined

  return (
    <section className="todo-page calendar-page" data-hydrated={today ? 'true' : undefined}>
      <h1>Calendar</h1>
      <div className="session-actions">
        <SignOutButton />
      </div>
      {ym === null ? (
        <p role="status">Loading the current month…</p>
      ) : (
        <>
          <h2 id="calendar-month">{monthLabel(ym)}</h2>
          <nav className="calendar-controls" aria-label="Month navigation">
            {/* Month prefetch can race with a page reload in WebKit. */}
            {previous ? (
              <Link href={monthHref(formatMonthParam(previous))} prefetch={false}>Previous month</Link>
            ) : (
              <span aria-disabled="true">Previous month</span>
            )}
            <button type="button" onClick={goToToday}>Today</button>
            {next ? (
              <Link href={monthHref(formatMonthParam(next))} prefetch={false}>Next month</Link>
            ) : (
              <span aria-disabled="true">Next month</span>
            )}
          </nav>
          <table aria-labelledby="calendar-month">
            <thead>
              <tr>
                {weekdays.map((weekday) => <th key={weekday} scope="col">{weekday}</th>)}
              </tr>
            </thead>
            <tbody>
              {weeks?.map((week) => (
                <tr key={week[0].date}>
                  {week.map((gridDay) => {
                    const { date, day, inMonth } = gridDay
                    const label = dayLabel(gridDay)
                    const isToday = date === today
                    const classes = [inMonth ? '' : 'outside', isToday ? 'today' : '']
                      .filter(Boolean).join(' ')
                    const todos = todosByDate?.[date]
                    const count = todos?.length ?? 0
                    const countLabel = todoCountLabel(count)

                    return (
                      <td key={date} className={classes} aria-current={isToday ? 'date' : undefined}>
                        <span className="visually-hidden">{label}</span>
                        <span className="calendar-day cell-day-number" aria-hidden="true">{day}</span>
                        {isToday && <span className="visually-hidden">Today</span>}
                        <button
                          type="button"
                          className="day-select"
                          aria-label={`${label}, ${countLabel}`}
                          aria-pressed={date === selectedDate}
                          onClick={() => setSelectedDate(date)}
                        >
                          <span className="calendar-day">{day}</span>
                          {count > 0 ? (
                            <span className="day-count">{countLabel}</span>
                          ) : null}
                        </button>
                        {todos && <CalendarTodoList todos={todos} />}
                      </td>
                    )
                  })}
                </tr>
              ))}
            </tbody>
          </table>
          {panelLabel && (
            <section className="day-panel" aria-label={panelLabel}>
              <h3>{panelLabel}</h3>
              {selectedTodos?.length ? (
                <CalendarTodoList todos={selectedTodos} />
              ) : (
                <p>No todos on this day.</p>
              )}
            </section>
          )}
        </>
      )}
    </section>
  )
}
