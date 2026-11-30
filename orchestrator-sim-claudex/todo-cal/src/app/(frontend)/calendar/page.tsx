import { connection } from 'next/server'
import { getPayload } from 'payload'
import { formatMonthParam, monthGrid, parseMonthParam } from '@/lib/calendar'
import { requireUser } from '@/lib/session'
import config from '@/payload.config'
import { CalendarView, type CalendarTodo } from './CalendarView'

export default async function CalendarPage({
  searchParams,
}: {
  searchParams: Promise<{ month?: string | string[] }>
}) {
  await connection()
  const user = await requireUser()
  const ym = parseMonthParam((await searchParams).month)
  if (!ym) return <CalendarView ym={null} />

  const weeks = monthGrid(ym)
  const firstDate = weeks[0][0].date
  const lastDate = weeks[weeks.length - 1][6].date
  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    collection: 'todos',
    where: { dueDate: { greater_than_equal: firstDate, less_than_equal: lastDate } },
    sort: ['createdAt', 'id'],
    pagination: false,
    user,
    overrideAccess: false,
  })

  const todosByDate: Record<string, CalendarTodo[]> = {}
  for (const { id, title, completed, dueDate } of docs) {
    if (!dueDate) continue
    const todos = (todosByDate[dueDate] ??= [])
    todos.push({ id, title, completed: Boolean(completed) })
  }

  return (
    <CalendarView key={formatMonthParam(ym)} ym={ym} weeks={weeks} todosByDate={todosByDate} />
  )
}
