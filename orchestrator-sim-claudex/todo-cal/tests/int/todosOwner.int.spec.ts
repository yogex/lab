import { getPayload, type Payload, type Where } from 'payload'
import { beforeAll, beforeEach, describe, expect, it } from 'vitest'
import config from '@/payload.config'
import type { User } from '@/payload-types'
import { createAccount, resetAccounts, userA, userB } from '../helpers/accounts'
import { seedLegacyTodos } from '../helpers/seedTodos'

let payload: Payload
let alice: User
let bob: User

const collection = 'todos' as const
const access = { collection, overrideAccess: false }
const bulkWhere = { title: { exists: true } }

beforeAll(async () => {
  payload = await getPayload({ config })
})

beforeEach(async () => {
  await resetAccounts()
  alice = await createAccount(userA)
  bob = await createAccount(userB)
})

function createTodo(user: User, title: string) {
  return payload.create({ ...access, user, data: { title } })
}

describe('todo ownership', () => {
  it('sets the owner from the request and ignores later owner changes', async () => {
    const data = { title: 'A1', owner: bob.id }
    const todo = await payload.create({ ...access, user: alice, data })
    expect(todo).toMatchObject({ owner: alice.id })

    for (const owner of [bob.id, null]) {
      const update = { completed: false, owner }
      const saved = await payload.update({ ...access, id: todo.id, user: alice, data: update })
      expect(saved).toMatchObject({ owner: alice.id })
    }

    const saved = await payload.findByID({ ...access, id: todo.id, user: alice })
    expect(saved).toMatchObject({ owner: alice.id })
  })

  it('lists only the caller’s todos and hides other owners’ IDs', async () => {
    const a1 = await createTodo(alice, 'A1')
    const b1 = await createTodo(bob, 'B1')
    const { docs } = await payload.find({ ...access, user: bob })
    expect(docs.map(({ id }) => id)).toEqual([b1.id])

    for (const id of [a1.id, 999999]) {
      await expect(payload.findByID({ ...access, id, user: bob })).rejects.toMatchObject({
        status: 404,
      })
    }
  })

  it('scopes both single and bulk changes to the caller', async () => {
    const a1 = await createTodo(alice, 'A1')
    const data = { completed: true }
    for (const id of [a1.id, 999999]) {
      await expect(payload.update({ ...access, id, data, user: bob })).rejects.toMatchObject({
        status: 404,
      })
      await expect(payload.delete({ ...access, id, user: bob })).rejects.toMatchObject({
        status: 404,
      })
    }

    const update = await payload.update({ ...access, where: bulkWhere, data, user: bob })
    expect(update.docs).toHaveLength(0)
    const deletion = await payload.delete({ ...access, where: bulkWhere, user: bob })
    expect(deletion.docs).toHaveLength(0)
    const saved = await payload.findByID({ ...access, id: a1.id, user: alice })
    expect(saved).toMatchObject({ title: 'A1', completed: false })
  })

  it('refuses signed-out creation and listing', async () => {
    await expect(payload.create({ ...access, data: { title: 'Guest todo' } })).rejects.toMatchObject({
      status: 403,
    })
    await expect(payload.find(access)).rejects.toMatchObject({ status: 403 })
  })

  it('keeps legacy todos in storage and hides them from all filtered results', async () => {
    await seedLegacyTodos([{ title: 'Legacy', dueDate: '2026-12-05' }])
    const filters: (Where | undefined)[] = [
      undefined,
      { owner: { exists: false } },
      { dueDate: { equals: '2026-12-05' } },
    ]
    for (const where of filters) {
      const { docs } = await payload.find({ ...access, user: alice, where })
      expect(docs).toHaveLength(0)
    }
    const stored = await payload.count({
      collection, where: { title: { equals: 'Legacy' } }, overrideAccess: true,
    })
    expect(stored.totalDocs).toBe(1)
  })

  it('keeps a todo hidden and clears its owner when the account is deleted', async () => {
    const b1 = await createTodo(bob, 'B1')
    await payload.delete({ collection: 'users', id: bob.id, overrideAccess: true })

    const stored = await payload.findByID({ collection, id: b1.id, overrideAccess: true })
    expect(stored).toMatchObject({ title: 'B1', owner: null })
    for (const user of [alice, bob]) {
      const { docs } = await payload.find({ ...access, user })
      expect(docs).toHaveLength(0)
    }
  })
})
