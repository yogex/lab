import config from '@payload-config'
import Link from 'next/link'
import { getPayload } from 'payload'
import React from 'react'

import { CalendarView, type CalendarTodo } from './CalendarView'

// Always read the database so the calendar shows the current todos.
export const dynamic = 'force-dynamic'

export const metadata = { title: 'Calendar · Todo + Calendar' }

type Props = { searchParams: Promise<{ month?: string | string[] }> }

export default async function CalendarPage({ searchParams }: Props) {
  const { month: rawMonth } = await searchParams
  const month = Array.isArray(rawMonth) ? rawMonth[0] : rawMonth

  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    collection: 'todos',
    where: { dueDate: { exists: true } },
    sort: ['dueDate', 'createdAt', 'id'],
    limit: 0,
    pagination: false,
  })
  const todos: CalendarTodo[] = docs
    .filter((doc): doc is typeof doc & { dueDate: string } => typeof doc.dueDate === 'string')
    .map(({ id, title, completed, dueDate }) => ({ id, title, completed: !!completed, dueDate }))

  return (
    <main className="app">
      <nav aria-label="Pages" className="app-nav">
        <Link href="/">Todos</Link>
      </nav>
      <h1>Calendar</h1>
      <CalendarView todos={todos} month={month ?? null} />
    </main>
  )
}
