import config from '@/payload.config'
import { getPayload } from 'payload'
import { TodoList } from './TodoList'

export const dynamic = 'force-dynamic'

export default async function HomePage() {
  const payload = await getPayload({ config })
  const { docs } = await payload.find({ collection: 'todos', pagination: false, sort: ['-createdAt', '-id'] })

  return (
    <main>
      <h1>Daylist</h1>
      <TodoList initialTodos={docs} />
    </main>
  )
}
