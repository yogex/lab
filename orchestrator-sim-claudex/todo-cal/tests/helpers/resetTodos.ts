import { getPayload } from 'payload'
import config from '../../src/payload.config.js'

export async function resetTodos(): Promise<void> {
  const payload = await getPayload({ config })
  await payload.delete({ collection: 'todos', where: { id: { exists: true } } })
}
