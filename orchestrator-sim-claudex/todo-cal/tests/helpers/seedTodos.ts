import { setTimeout } from 'node:timers/promises'
import { getPayload } from 'payload'
import config from '../../src/payload.config.js'

export async function seedTodos(
  items: { title: string; completed?: boolean; dueDate?: string }[],
): Promise<void> {
  const payload = await getPayload({ config })
  for (const [index, item] of items.entries()) {
    if (index > 0) await setTimeout(5)
    await payload.create({ collection: 'todos', data: item })
  }
}
