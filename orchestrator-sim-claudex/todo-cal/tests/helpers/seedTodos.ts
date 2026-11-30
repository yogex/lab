import { setTimeout } from 'node:timers/promises'
import { getPayload } from 'payload'
import config from '../../src/payload.config.js'
import type { User } from '../../src/payload-types'
import { createAccount } from './accounts'

export async function seedTodos(
  owner: User,
  items: { title: string; completed?: boolean; dueDate?: string }[],
): Promise<void> {
  const payload = await getPayload({ config })
  for (const [index, item] of items.entries()) {
    if (index > 0) await setTimeout(5)
    await payload.create({
      collection: 'todos', data: item, user: owner, overrideAccess: false,
    })
  }
}

export async function seedLegacyTodos(items: { title: string; dueDate?: string }[]): Promise<void> {
  const payload = await getPayload({ config })
  const legacyAccount = { email: 'legacy@example.com', password: 'legacy-password-1' }
  const { docs } = await payload.find({
    collection: 'users',
    where: { email: { equals: legacyAccount.email } },
    limit: 1,
    overrideAccess: true,
  })
  const owner = docs[0] ?? await createAccount(legacyAccount)
  for (const item of items) {
    const { id } = await payload.create({
      collection: 'todos', data: item, user: owner, overrideAccess: false,
    })
    await payload.update({
      collection: 'todos', id, data: { owner: null }, overrideAccess: true,
    })
  }
}
