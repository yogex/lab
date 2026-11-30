import { getPayload, type Payload } from 'payload'
import { beforeAll, beforeEach, describe, expect, it } from 'vitest'
import config from '@/payload.config'
import type { User } from '@/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'

let payload: Payload
let user: User

describe('todo due dates in Payload', () => {
  beforeAll(async () => {
    payload = await getPayload({ config })
    await resetAccounts()
    user = await createAccount(userA)
  })

  beforeEach(async () => {
    await payload.delete({ collection: 'todos', where: { id: { exists: true } } })
  })

  function createTodo(dueDate?: string) {
    return payload.create({
      collection: 'todos',
      data: { title: 'Pay rent', ...(dueDate === undefined ? {} : { dueDate }) },
      user, overrideAccess: false,
    })
  }

  it('stores and returns the exact day', async () => {
    const created = await createTodo('2026-12-05')
    expect(created).toHaveProperty('dueDate', '2026-12-05')
    const stored = await payload.findByID({
      collection: 'todos', id: created.id, user, overrideAccess: false,
    })
    expect(stored).toHaveProperty('dueDate', '2026-12-05')
  })

  it.each([undefined, ''])('stores no date when given %s', async (value) => {
    const created = await createTodo(value)
    expect(created.title).toBe('Pay rent')
    const stored = await payload.findByID({
      collection: 'todos', id: created.id, user, overrideAccess: false,
    })
    expect(stored).toHaveProperty('dueDate', null)
  })

  it.each([
    '2026-02-30', '2025-02-29', '2026-13-01', '26-1-1', '2026-12-05T10:00', '  ', 'abc',
  ])('rejects %j without storing a todo', async (value) => {
    await expect(createTodo(value)).rejects.toThrow()
    const { docs } = await payload.find({ collection: 'todos', user, overrideAccess: false })
    expect(docs).toHaveLength(0)
  })

  it.each([
    { original: '2026-12-05', replacement: '2027-01-01', expected: '2026-12-05' },
    { original: '2026-12-05', replacement: '', expected: '2026-12-05' },
    { original: undefined, replacement: '2027-01-01', expected: null },
  ])('preserves $original when an update supplies $replacement', async ({
    original, replacement, expected,
  }) => {
    const { id } = await createTodo(original)
    await payload.update({
      collection: 'todos', id, data: { dueDate: replacement }, user, overrideAccess: false,
    })
    const stored = await payload.findByID({ collection: 'todos', id, user, overrideAccess: false })
    expect(stored).toHaveProperty('dueDate', expected)
  })

  it('allows completion updates on dated todos', async () => {
    const { id } = await createTodo('2026-12-05')
    const updated = await payload.update({
      collection: 'todos', id, data: { completed: true }, user, overrideAccess: false,
    })
    expect(updated).toMatchObject({ completed: true, dueDate: '2026-12-05' })
  })
})
