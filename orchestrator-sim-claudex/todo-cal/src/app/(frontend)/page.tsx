import Link from 'next/link'
import { connection } from 'next/server'
import { getPayload } from 'payload'
import config from '@/payload.config'
import { TodoApp } from './TodoApp'

export default async function HomePage() {
  await connection()
  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    collection: 'todos',
    sort: ['-createdAt', '-id'],
    pagination: false,
    overrideAccess: false,
  })

  return (
    <section className="todo-page">
      <h1>Todos</h1>
      <div className="page-links"><Link href="/calendar">Calendar</Link></div>
      <TodoApp initialTodos={docs} />
    </section>
  )
}
