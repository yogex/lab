import { expect, request, test, type APIRequestContext } from '@playwright/test'
import type { User } from '../../src/payload-types'
import { createAccount, resetAccounts, userA, userB } from '../helpers/accounts'
import { seedLegacyTodos } from '../helpers/seedTodos'

let alice: User
let bob: User
let aliceSession: APIRequestContext
let bobSession: APIRequestContext
let guest: APIRequestContext
let aliceToken: string

const todosURL = '/api/todos'

test.beforeEach(async ({ baseURL }) => {
  await resetAccounts()
  alice = await createAccount(userA)
  bob = await createAccount(userB)
  aliceSession = await request.newContext({ baseURL })
  bobSession = await request.newContext({ baseURL })
  guest = await request.newContext({ baseURL })

  const login = await aliceSession.post('/api/users/login', { data: userA })
  expect(login.status()).toBe(200)
  const { token }: { token: string } = await login.json()
  aliceToken = token
  expect((await bobSession.post('/api/users/login', { data: userB })).status()).toBe(200)
})

test.afterEach(async () => {
  await aliceSession?.dispose()
  await bobSession?.dispose()
  await guest?.dispose()
})

async function createAliceTodo() {
  const response = await aliceSession.post(todosURL, {
    data: { title: 'A1', dueDate: '2026-12-05', owner: bob.id },
  })
  expect(response.status()).toBe(201)
  const { doc } = await response.json()
  return doc
}

async function expectEmptyList(session: APIRequestContext, url: string) {
  const response = await session.get(url)
  expect(response.status()).toBe(200)
  expect((await response.json()).docs).toEqual([])
}

test('sets the owner on create and prevents changing it', async () => {
  const doc = await createAliceTodo()
  expect(doc.owner).toBe(alice.id)

  for (const owner of [bob.id, null]) {
    const response = await aliceSession.patch(`${todosURL}/${doc.id}`, { data: { owner } })
    expect(response.status()).toBe(200)
    expect((await response.json()).doc.owner).toBe(alice.id)
  }
})

test('filters foreign and legacy todos and refuses foreign single and bulk changes', async () => {
  const doc = await createAliceTodo()
  await seedLegacyTodos([{ title: 'Legacy REST todo', dueDate: '2026-12-05' }])

  const ownURL = `${todosURL}/${doc.id}`
  const missingURL = `${todosURL}/999999`
  await expectEmptyList(bobSession, todosURL)
  await expectEmptyList(bobSession, `${todosURL}?where[owner][equals]=${alice.id}`)
  await expectEmptyList(bobSession, `${todosURL}?where[owner][exists]=false`)
  await expectEmptyList(aliceSession, `${todosURL}?where[owner][exists]=false`)

  expect((await bobSession.get(ownURL)).status()).toBe(404)
  const data = { completed: true }
  const update = await bobSession.patch(ownURL, { data })
  const updateMissing = await bobSession.patch(missingURL, { data })
  expect([403, 404]).toContain(update.status())
  expect(update.status()).toBe(updateMissing.status())
  expect(await update.json()).toEqual(await updateMissing.json())

  const deletion = await bobSession.delete(ownURL)
  const deletionMissing = await bobSession.delete(missingURL)
  expect([403, 404]).toContain(deletion.status())
  expect(deletion.status()).toBe(deletionMissing.status())
  expect(await deletion.json()).toEqual(await deletionMissing.json())

  const bulkURL = `${todosURL}?where[title][exists]=true`
  expect((await bobSession.patch(bulkURL, { data })).status()).toBe(200)
  expect((await bobSession.delete(bulkURL)).status()).toBe(200)

  const saved = await aliceSession.get(ownURL)
  expect(saved.status()).toBe(200)
  expect(await saved.json()).toMatchObject({ title: 'A1', owner: alice.id, completed: false })
  const list = await aliceSession.get(todosURL)
  expect(list.status()).toBe(200)
  expect((await list.json()).docs.map(({ id }: { id: number }) => id)).toEqual([doc.id])
})

test('refuses anonymous requests and stops accepting a session after logout', async () => {
  const doc = await createAliceTodo()
  const docURL = `${todosURL}/${doc.id}`
  expect((await guest.post(todosURL, { data: { title: 'Guest todo' } })).status()).toBe(403)
  expect((await guest.get(todosURL)).status()).toBe(403)
  expect((await guest.get(docURL)).status()).toBe(403)
  expect((await guest.patch(docURL, { data: { completed: true } })).status()).toBe(403)
  expect((await guest.delete(docURL)).status()).toBe(403)

  expect(typeof aliceToken).toBe('string')
  const headers = { Authorization: `JWT ${aliceToken}` }
  expect((await guest.get(todosURL, { headers })).status()).toBe(200)
  expect((await aliceSession.post('/api/users/logout')).status()).toBe(200)
  expect((await guest.get(todosURL, { headers })).status()).toBe(403)
})
