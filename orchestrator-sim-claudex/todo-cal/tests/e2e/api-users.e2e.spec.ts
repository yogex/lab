import { expect, request, test } from '@playwright/test'
import type { APIRequestContext } from '@playwright/test'
import { getPayload } from 'payload'
import config from '../../src/payload.config.js'
import { createAccount, resetAccounts, userA, userB } from '../helpers/accounts'
import type { User } from '../../src/payload-types'

let a: User
let b: User
let signedIn: APIRequestContext
let guest: APIRequestContext

test.beforeEach(async ({ baseURL }) => {
  await resetAccounts()
  a = await createAccount(userA)
  b = await createAccount(userB)
  signedIn = await request.newContext({ baseURL })
  guest = await request.newContext({ baseURL })
  expect((await signedIn.post('/api/users/login', { data: userB })).status()).toBe(200)
})

test.afterEach(async () => {
  await signedIn?.dispose()
  await guest?.dispose()
})

test('the accounts API exposes and changes only the requesting account', async () => {
  const list = await signedIn.get('/api/users')
  expect(list.status()).toBe(200)
  expect((await list.json()).docs.map((doc: User) => doc.id)).toEqual([b.id])

  const path = `/api/users/${a.id}`
  expect([403, 404]).toContain((await signedIn.get(path)).status())
  expect([403, 404]).toContain((await signedIn.patch(path, {
    data: { email: 'changed@example.com' },
  })).status())
  expect((await guest.post('/api/users/login', { data: userA })).status()).toBe(200)

  expect([403, 404]).toContain((await signedIn.delete(path)).status())
  const payload = await getPayload({ config })
  expect((await payload.findByID({ collection: 'users', id: a.id })).email).toBe('alice@example.com')
})

test('signed-out clients can register but cannot list accounts', async () => {
  expect((await guest.get('/api/users')).status()).toBe(403)
  expect((await guest.post('/api/users', {
    data: { email: 'dora@example.com', password: 'dora-password-1' },
  })).status()).toBe(201)

  const duplicate = await guest.post('/api/users', {
    data: { ...userB, email: ' BOB@example.com ' },
  })
  expect(duplicate.status()).toBe(400)
  expect((await duplicate.json()).errors[0].data.errors).toContainEqual({
    path: 'email', message: 'An account with this email already exists.',
  })

  const invalid = await guest.post('/api/users', {
    data: { email: 'dora2@example.com', password: 'short' },
  })
  expect(invalid.status()).toBe(400)
  expect((await invalid.json()).errors[0].data.errors).toContainEqual({
    path: 'password', message: 'Password must be at least 8 characters.',
  })
})

test('the API refuses password recovery and account unlock', async () => {
  for (const email of ['alice@example.com', 'nobody@example.com']) {
    expect((await guest.post('/api/users/forgot-password', { data: { email } })).status()).toBe(403)
  }
  expect((await guest.post('/api/users/reset-password', {
    data: { token: 'x', password: 'new-password-1' },
  })).status()).toBe(403)
  expect((await signedIn.post('/api/users/unlock', { data: { email: userA.email } })).status()).toBe(403)
})

test('ordinary accounts cannot read or write admin document locks', async () => {
  const path = '/api/payload-locked-documents'
  const payload = await getPayload({ config })
  const lock = await payload.create({
    collection: 'payload-locked-documents',
    data: { globalSlug: 'test-lock', user: { relationTo: 'users', value: a.id } },
    overrideAccess: true,
  })

  try {
    expect((await signedIn.get(path)).status()).toBe(403)
    expect((await signedIn.post(path, {
      data: { globalSlug: 'another-lock', user: { relationTo: 'users', value: b.id } },
    })).status()).toBe(403)
    expect((await signedIn.patch(`${path}/${lock.id}`, { data: { globalSlug: 'changed-lock' } })).status()).toBe(403)
    expect((await signedIn.delete(`${path}/${lock.id}`)).status()).toBe(403)
  } finally {
    await payload.delete({ collection: 'payload-locked-documents', id: lock.id, overrideAccess: true })
  }
})

test('wrong password, unknown email and a locked account get identical login errors', async () => {
  const wrong = 'wrong-password'
  const invalid = await guest.post('/api/users/login', { data: { ...userA, password: wrong } })
  const unknown = await guest.post('/api/users/login', {
    data: { email: 'nobody@example.com', password: wrong },
  })
  const expected = { errors: [{ message: 'Email or password is incorrect' }] }
  for (const response of [invalid, unknown]) {
    expect(response.status()).toBe(401)
    expect(await response.json()).toEqual(expected)
  }

  const carol = { email: 'carol@example.com', password: 'carol-password-1' }
  await createAccount(carol)
  for (let attempt = 0; attempt < 5; attempt++) {
    const failed = await guest.post('/api/users/login', { data: { ...carol, password: wrong } })
    expect(failed.status()).toBe(401)
    expect(await failed.json()).toEqual(expected)
  }
  const locked = await guest.post('/api/users/login', { data: carol })
  expect(locked.status()).toBe(401)
  expect(await locked.json()).toEqual(expected)
  expect(locked.headers()['set-cookie']).toBeUndefined()
})

test('login accepts mixed case and surrounding spaces in an email', async () => {
  expect((await guest.post('/api/users/login', {
    data: { ...userA, email: ' ALICE@Example.com ' },
  })).status()).toBe(200)
})
