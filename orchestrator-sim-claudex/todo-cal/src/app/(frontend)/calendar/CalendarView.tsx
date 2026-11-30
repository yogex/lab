'use client'

import { useEffect, useState } from 'react'
import { formatMonthParam, monthLabel, type GridDay, type YearMonth } from '@/lib/calendar'

export type CalendarTodo = { id: number; title: string; completed: boolean }

interface CalendarViewProps {
  ym: YearMonth | null
  weeks?: GridDay[][]
  todosByDate?: Record<string, CalendarTodo[]>
}

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']

export function CalendarView({ ym, weeks, todosByDate }: CalendarViewProps) {
  const [today, setToday] = useState<string>()

  useEffect(() => {
    const frame = requestAnimationFrame(() => {
      const now = new Date()
      const month = formatMonthParam({ year: now.getFullYear(), month: now.getMonth() + 1 })
      setToday(`${month}-${String(now.getDate()).padStart(2, '0')}`)
    })
    return () => cancelAnimationFrame(frame)
  }, [])

  return (
    <section className="todo-page calendar-page" data-hydrated={today ? 'true' : undefined}>
      <h1>Calendar</h1>
      {ym === null ? (
        <p role="status">Loading the current month…</p>
      ) : (
        <>
          <h2 id="calendar-month">{monthLabel(ym)}</h2>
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
