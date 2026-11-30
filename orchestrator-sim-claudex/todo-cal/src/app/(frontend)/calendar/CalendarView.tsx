'use client'

import Link from 'next/link'
import { useRouter } from 'next/navigation'
import { useEffect, useState } from 'react'
import {
  formatMonthParam,
  monthLabel,
  shiftMonth,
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

export function CalendarView({ ym, weeks, todosByDate }: CalendarViewProps) {
  const router = useRouter()
  const [today, setToday] = useState<string>()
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

  return (
    <section className="todo-page calendar-page" data-hydrated={today ? 'true' : undefined}>
      <h1>Calendar</h1>
      <div className="page-links">
        <Link href="/">Todos</Link>
        <SignOutButton />
      </div>
      {ym === null ? (
        <p role="status">Loading the current month…</p>
      ) : (
        <>
          <h2 id="calendar-month">{monthLabel(ym)}</h2>
          <nav className="calendar-controls" aria-label="Month navigation">
            {previous ? (
              <Link href={monthHref(formatMonthParam(previous))}>Previous month</Link>
            ) : (
              <span aria-disabled="true">Previous month</span>
            )}
            <button type="button" onClick={goToToday}>Today</button>
            {next ? (
              <Link href={monthHref(formatMonthParam(next))}>Next month</Link>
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
                  {week.map(({ date, day, inMonth }) => {
                    const [year, month] = date.split('-').map(Number)
                    const isToday = date === today
                    const classes = [inMonth ? '' : 'outside', isToday ? 'today' : '']
                      .filter(Boolean).join(' ')
                    const todos = todosByDate?.[date]

                    return (
                      <td key={date} className={classes} aria-current={isToday ? 'date' : undefined}>
                        <span className="visually-hidden">{day} {monthLabel({ year, month })}</span>
                        <span className="calendar-day" aria-hidden="true">{day}</span>
                        {isToday && <span className="visually-hidden">Today</span>}
                        {todos && (
                          <ul role="list">
                            {todos.map(({ id, title, completed }) => (
                              <li key={id}>{completed ? <s className="done">{title}</s> : title}</li>
                            ))}
                          </ul>
                        )}
                      </td>
                    )
                  })}
                </tr>
              ))}
            </tbody>
          </table>
        </>
      )}
    </section>
  )
}
