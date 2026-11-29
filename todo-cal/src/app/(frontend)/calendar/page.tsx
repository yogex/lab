import config from '@payload-config'
import { getPayload } from 'payload'
import React from 'react'

import { ownTodosFindArgs } from '@/lib/owner'
import { requireUser } from '@/lib/session'

import { CalendarView, type CalendarTodo } from './CalendarView'

// Always read the database so the calendar shows the current todos.
export const dynamic = 'force-dynamic'

export const metadata = { title: 'Calendar · Todo + Calendar' }

type Props = { searchParams: Promise<{ month?: string | string[]; day?: string | string[] }> }

export default async function CalendarPage({ searchParams }: Props) {
  const { month: rawMonth, day: rawDay } = await searchParams
  const month = Array.isArray(rawMonth) ? rawMonth[0] : rawMonth
  const day = Array.isArray(rawDay) ? rawDay[0] : rawDay

  // Signed-out visitors go to sign-in (and come back here) before any todo is read (FR-007).
  const query = new URLSearchParams()
  if (month !== undefined) query.set('month', month)
  if (day !== undefined) query.set('day', day)
  const nextPath = query.size > 0 ? `/calendar?${query.toString()}` : '/calendar'
  const user = await requireUser(nextPath)

  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    // As the signed-in user, with access control on: only their own todos (FR-013).
    ...ownTodosFindArgs(user),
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
      <h1>Calendar</h1>
      <CalendarView todos={todos} month={month ?? null} day={day ?? null} />
    </main>
  )
}
