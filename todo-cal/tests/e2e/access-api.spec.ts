import type { APIRequestContext, APIResponse } from '@playwright/test'

import { expect, test } from './fixtures'
import { anonRequest, newCredentials, signUpViaApi } from './helpers/auth'

// F4 server-side access control, proven through the REST API
// (specs/004-user-auth contracts/rest-api.md; AC1, AC3, AC4, AC5).

type FieldErrors = { errors?: { data?: { errors?: { path?: string; message?: string }[] } }[] }

async function fieldErrors(res: APIResponse) {
  const body = (await res.json()) as FieldErrors
  return body.errors?.flatMap((e) => e.data?.errors ?? []) ?? []
}

test.describe('F4 users REST', () => {
  test.use({ signedIn: false })

  let anon: APIRequestContext
  test.beforeEach(async ({ playwright, baseURL }) => {
    anon = await anonRequest(playwright, baseURL!)
  })
  test.afterEach(async () => {
    await anon.dispose()
  })

  test('AC1: POST /api/users stores the email trimmed and lowercased', async ({}, testInfo) => {
    const creds = newCredentials(testInfo)
    const res = await anon.post('/api/users', { data: { email: `  ${creds.email.toUpperCase()}  `, password: creds.password } })
    expect(res.status()).toBe(201)
    const { doc } = (await res.json()) as { doc: { email: string; hash?: string; salt?: string } }
    expect(doc.email).toBe(creds.email)
    expect(doc.hash).toBeUndefined()
    expect(doc.salt).toBeUndefined()
  })

  test('AC1: POST /api/users rejects a duplicate email in any case with 400 on path email', async ({}, testInfo) => {
    const creds = newCredentials(testInfo)
    expect((await anon.post('/api/users', { data: creds })).status()).toBe(201)
    for (const email of [creds.email, creds.email.toUpperCase(), ` ${creds.email} `]) {
      const res = await anon.post('/api/users', { data: { email, password: newCredentials(testInfo).password } })
      expect(res.status(), email).toBe(400)
      expect((await fieldErrors(res)).map((e) => e.path)).toContain('email')
    }
  })

  test('AC1: POST /api/users rejects a 7-character password with 400 and the password message', async ({}, testInfo) => {
    const creds = newCredentials(testInfo)
    const res = await anon.post('/api/users', { data: { email: creds.email, password: creds.password.slice(0, 7) } })
    expect(res.status()).toBe(400)
    expect(await fieldErrors(res)).toContainEqual(
      expect.objectContaining({ path: 'password', message: 'Password must be at least 8 characters.' }),
    )
    // Nothing was created: the same email can still sign up.
    expect((await anon.post('/api/users', { data: creds })).status()).toBe(201)
  })

  test('AC1: POST /api/users rejects a malformed email with 400 on path email', async ({}, testInfo) => {
    const { password } = newCredentials(testInfo)
    for (const email of ['not-an-email', 'a@b', '']) {
      const res = await anon.post('/api/users', { data: { email, password } })
      expect(res.status(), JSON.stringify(email)).toBe(400)
      expect((await fieldErrors(res)).map((e) => e.path)).toContain('email')
    }
  })

  test('AC1: login failures for wrong password, unknown email and locked account return an identical 401 body', async ({}, testInfo) => {
    const creds = newCredentials(testInfo)
    const locked = newCredentials(testInfo)
    expect((await anon.post('/api/users', { data: creds })).status()).toBe(201)
    expect((await anon.post('/api/users', { data: locked })).status()).toBe(201)

    async function login(email: string, password: string) {
      const res = await anon.post('/api/users/login', { data: { email, password } })
      return { status: res.status(), body: await res.json() }
    }

    const wrongPassword = await login(creds.email, `${creds.password}x`)
    const unknownEmail = await login(newCredentials(testInfo).email, creds.password)
    for (let i = 0; i < 5; i++) await login(locked.email, `${locked.password}x`)
    const lockedAccount = await login(locked.email, locked.password)

    expect(wrongPassword).toEqual({ status: 401, body: { errors: [{ message: 'Email or password is incorrect.' }] } })
    expect(unknownEmail).toEqual(wrongPassword)
    expect(lockedAccount).toEqual(wrongPassword)
  })
})
