import { getPayload } from 'payload'
import config from '../../src/payload.config.js'
import type { User } from '../../src/payload-types.js'

export type TestAccount = { email: string; password: string }

export const userA: TestAccount = { email: 'alice@example.com', password: 'alice-password-1' }
export const userB: TestAccount = { email: 'bob@example.com', password: 'bob-password-1' }

export async function resetAccounts(): Promise<void> {
  const payload = await getPayload({ config })
  const where = { id: { exists: true } }
  await payload.delete({ collection: 'todos', where, overrideAccess: true })
  await payload.delete({ collection: 'users', where, overrideAccess: true })
}

export async function createAccount(account: TestAccount): Promise<User> {
  const payload = await getPayload({ config })
  return payload.create({ collection: 'users', data: account, overrideAccess: true })
}
