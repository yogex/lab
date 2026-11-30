import { getPayload, type Payload } from 'payload'
import { beforeAll, beforeEach, describe, expect, it } from 'vitest'
import config from '@/payload.config'
import type { User } from '@/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'

let payload: Payload
let user: User

describe('todos collection', () => {
  beforeAll(async () => {
    payload = await getPayload({ config })
    await resetAccounts()
    user = await createAccount(userA)
  })

  beforeEach(async () => {
    await payload.delete({ collection: 'todos', where: { id: { exists: true } } })
  })

  async function createTodo(title: string) {
    return payload.create({ collection: 'todos', data: { title }, user, overrideAccess: false })
  }

  it('stores a trimmed title and defaults to incomplete', async () => {
    const { id } = await createTodo(' \tBuy  milk\n ')
    const stored = await payload.findByID({ collection: 'todos', id, user, overrideAccess: false })
    expect(stored).toMatchObject({ title: 'Buy  milk', completed: false })
  })

  it.each([
    ['empty', ''],
    ['whitespace-only', '   '],
    ['overlong', 'a'.repeat(201)],
  ])('rejects a %s title without storing it', async (_description, title) => {
    await expect(createTodo(title)).rejects.toThrow()
    expect((await payload.count({ collection: 'todos' })).totalDocs).toBe(0)
  })

  it.each(['a', '😀'])('accepts 200 characters of %s after trimming', async (character) => {
    const title = character.repeat(200)
    expect((await createTodo(` ${title} `)).title).toBe(title)
  })

  it('stores identical titles as separate todos', async () => {
    const first = await createTodo('Same title')
    const second = await createTodo('Same title')
    expect(second.id).not.toBe(first.id)
    expect((await payload.count({ collection: 'todos' })).totalDocs).toBe(2)
  })

  it('uses descending id to break creation timestamp ties', async () => {
    const older = await createTodo('Older')
    const newer = await createTodo('Newer')
    const createdAt = '2026-01-01T00:00:00.000Z'
    await payload.update({
      collection: 'todos',
      where: { id: { in: [older.id, newer.id] } },
      data: { createdAt },
    })

    const { docs } = await payload.find({ collection: 'todos', sort: ['-createdAt', '-id'] })
    expect(docs.map(({ id, createdAt }) => ({ id, createdAt }))).toEqual([
      { id: newer.id, createdAt },
      { id: older.id, createdAt },
    ])
  })

  it('persists updates to completion', async () => {
    const { id } = await createTodo('Update me')
    await payload.update({
      collection: 'todos',
      id,
      data: { completed: true },
      user,
      overrideAccess: false,
    })
    const stored = await payload.findByID({ collection: 'todos', id })
    expect(stored.completed).toBe(true)
  })

  it('removes a deleted todo', async () => {
    const { id } = await createTodo('Delete me')
    await payload.delete({ collection: 'todos', id, user, overrideAccess: false })
    expect((await payload.count({ collection: 'todos' })).totalDocs).toBe(0)
  })
})
