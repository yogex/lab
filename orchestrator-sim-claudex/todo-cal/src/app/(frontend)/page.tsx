import Link from 'next/link'
import { connection } from 'next/server'
import { getPayload } from 'payload'
import { requireUser } from '@/lib/session'
import config from '@/payload.config'
import { SignOutButton } from './SignOutButton'
import { TodoApp } from './TodoApp'

export default async function HomePage() {
  await connection()
  const user = await requireUser()
  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    collection: 'todos',
    sort: ['-createdAt', '-id'],
    pagination: false,
    user,
    overrideAccess: false,
  })

  return (
    <section className="todo-page">
      <h1>Todos</h1>
      <div className="page-links">
        {/* Calendar prefetch can race with a page reload in WebKit. */}
        <Link href="/calendar" prefetch={false}>Calendar</Link>
        <SignOutButton />
      </div>
      <TodoApp initialTodos={docs} />
    </section>
  )
}
