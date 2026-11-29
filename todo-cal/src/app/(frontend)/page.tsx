import config from '@payload-config'
import Link from 'next/link'
import { getPayload } from 'payload'
import React from 'react'

import { TodoList } from './TodoList'
import './styles.css'

// Always read the database so a reload shows the current list.
export const dynamic = 'force-dynamic'

export default async function HomePage() {
  const payload = await getPayload({ config })
  const { docs } = await payload.find({
    collection: 'todos',
    sort: ['-createdAt', '-id'],
    limit: 0,
    pagination: false,
  })

  return (
    <main className="app">
      <nav aria-label="Pages" className="app-nav">
        <Link href="/calendar">Calendar</Link>
      </nav>
      <h1>Todo + Calendar</h1>
      <TodoList initialTodos={docs} />
    </main>
  )
}
