// @vitest-environment node
import crypto from 'node:crypto'
import { AuthenticationError, Forbidden, getPayload, LockedAuth } from 'payload'
import type { Payload } from 'payload'
import { beforeEach, expect, test, vi } from 'vitest'
import { Users } from '@/collections/Users'
import type { User } from '@/payload-types'
import config from '@/payload.config'
import { createAccount, resetAccounts, userA, userB } from '../helpers/accounts'

let payload: Payload
let a: User
let b: User

beforeEach(async () => {
  payload = await getPayload({ config })
  await resetAccounts()
  a = await createAccount(userA)
  b = await createAccount(userB)
})

test('a user can read only their own account', async () => {
  const options = { collection: 'users', user: b, overrideAccess: false } as const
  const { docs } = await payload.find(options)
  expect(docs.map(({ id }) => id)).toEqual([b.id])
  await expect(payload.findByID({ ...options, id: a.id })).rejects.toMatchObject({ status: 404 })
})

test('a user cannot update or delete another account', async () => {
  const options = { collection: 'users', id: a.id, user: b, overrideAccess: false } as const
  await expect(payload.update({ ...options, data: { email: 'changed@example.com' } })).rejects.toThrow()
  await expect(payload.delete(options)).rejects.toThrow()
  const account = await payload.findByID({ collection: 'users', id: a.id })
  expect(account.email).toBe('alice@example.com')
})

test('a user can change their own password', async () => {
  const password = 'bob-password-2'
  await payload.update({
    collection: 'users', id: b.id, user: b, data: { password }, overrideAccess: false,
  })
  const result = await payload.login({
    collection: 'users', data: { email: b.email, password }, overrideAccess: false,
  })
  expect(result.user?.id).toBe(b.id)
})

test.each([
  { attempt: 'a wrong password', email: ' ALICE@Example.COM ', locked: false, error: AuthenticationError },
  { attempt: 'an unknown email', email: ' Nobody@Example.COM ', locked: false, error: AuthenticationError },
  { attempt: 'a locked account', email: userA.email, locked: true, error: LockedAuth },
])('login compares one password hash for $attempt', async ({ email, locked, error }) => {
  if (locked) {
    await payload.db.updateOne({
      collection: 'users',
      where: { id: { equals: a.id } },
      data: { lockUntil: new Date(Date.now() + 600_000).toISOString() },
    })
  }

  const password = 'wrong-password'
  const deriveHash = vi.spyOn(crypto, 'pbkdf2')
  const compareHash = vi.spyOn(crypto, 'timingSafeEqual')
  try {
    await expect(payload.login({
      collection: 'users', data: { email, password }, overrideAccess: false,
    })).rejects.toBeInstanceOf(error)

    expect(deriveHash).toHaveBeenCalledExactlyOnceWith(
      password, expect.any(String), payload.config.auth.passwordHashIterations, 32, 'sha256', expect.any(Function),
    )
    expect(compareHash).toHaveBeenCalledTimes(1)
  } finally {
    deriveHash.mockRestore()
    compareHash.mockRestore()
  }
})

test('signed-out clients cannot list accounts', async () => {
  await expect(payload.find({ collection: 'users', overrideAccess: false }))
    .rejects.toMatchObject({ status: 403 })
})

test('signed-out clients can create an account with a normalized email', async () => {
  const account = await payload.create({
    collection: 'users', data: { email: ' Carol@Example.COM ', password: 'carol-password-1' },
    overrideAccess: false,
  })
  expect(account.email).toBe('carol@example.com')
})

test('sign-up rejects a duplicate normalized email', async () => {
  await expect(payload.create({
    collection: 'users', data: { ...userA, email: ' ALICE@example.com ' }, overrideAccess: false,
  })).rejects.toMatchObject({
    data: { errors: [expect.objectContaining({ path: 'email', message: 'An account with this email already exists.' })] },
  })
  const { totalDocs } = await payload.count({
    collection: 'users', where: { email: { equals: 'alice@example.com' } },
  })
  expect(totalDocs).toBe(1)
})

test('sign-up rejects a short password without creating an account', async () => {
  const email = 'carol@example.com'
  await expect(payload.create({
    collection: 'users', data: { email, password: 'short' }, overrideAccess: false,
  })).rejects.toMatchObject({
    data: { errors: [expect.objectContaining({ path: 'password', message: 'Password must be at least 8 characters.' })] },
  })
  const { totalDocs } = await payload.count({ collection: 'users', where: { email: { equals: email } } })
  expect(totalDocs).toBe(0)
})

test('password recovery is forbidden', async () => {
  await expect(payload.forgotPassword({
    collection: 'users', data: { email: userA.email }, disableEmail: true, overrideAccess: false,
  })).rejects.toMatchObject({ status: 403 })
})

test('accounts are excluded from the admin panel and lock after five login failures for ten minutes', async () => {
  const req = { user: a } as Parameters<NonNullable<NonNullable<typeof Users.access>['admin']>>[0]['req']
  expect(await Users.access?.admin?.({ req })).toBe(false)
  expect(Users.auth).toMatchObject({ maxLoginAttempts: 5, lockTime: 600_000 })
})

test('the collection error hook gives authentication errors identical responses', async () => {
  const hook = Users.hooks?.afterError?.[0]
  expect(hook).toBeTypeOf('function')
  if (!hook) throw new Error('Users afterError hook missing')
  const apply = (error: Error) => hook({ error } as Parameters<typeof hook>[0])
  const response = { status: 401, response: { errors: [{ message: 'Email or password is incorrect' }] } }
  expect(await apply(new AuthenticationError())).toEqual(response)
  expect(await apply(new LockedAuth())).toEqual(response)
  expect(await apply(new Forbidden())).toBeUndefined()
})
