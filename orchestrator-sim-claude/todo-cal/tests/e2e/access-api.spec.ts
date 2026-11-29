import { readFileSync } from 'node:fs'
import path from 'node:path'

import type { APIRequestContext, APIResponse } from '@playwright/test'

import { expect, test } from './fixtures'
import { anonRequest, newCredentials, newUserContext } from './helpers/auth'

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

// ---------------------------------------------------------------------------

type TodoDoc = { id: number; title: string; completed?: boolean | null; owner?: unknown }

/** Owner id of a todo whether `owner` is an id or a populated user. */
function ownerId(doc: TodoDoc): unknown {
  const o = doc.owner
  return o && typeof o === 'object' ? (o as { id?: unknown }).id : o
}

async function create(request: APIRequestContext, data: Record<string, unknown>): Promise<TodoDoc> {
  const res = await request.post('/api/todos', { data })
  expect(res.status(), `create ${JSON.stringify(data)}`).toBe(201)
  return ((await res.json()) as { doc: TodoDoc }).doc
}

async function list(request: APIRequestContext, query = ''): Promise<TodoDoc[]> {
  const res = await request.get(`/api/todos?limit=0${query}`)
  expect(res.status()).toBe(200)
  return ((await res.json()) as { docs: TodoDoc[] }).docs
}

/** The todo stored with no owner by scripts/seed-ownerless.ts. */
function ownerlessId(): number {
  const file = path.resolve(test.info().config.rootDir, '../../data/e2e-ownerless.json')
  return (JSON.parse(readFileSync(file, 'utf8')) as { id: number }).id
}

const DENIED = [403, 404]

test.describe('F4 todos REST access', () => {
  let b: Awaited<ReturnType<typeof newUserContext>>
  let anon: APIRequestContext

  test.beforeEach(async ({ browser, baseURL, playwright }, testInfo) => {
    b = await newUserContext(browser, baseURL!, testInfo)
    anon = await anonRequest(playwright, baseURL!)
  })
  test.afterEach(async () => {
    await b.context.close()
    await anon.dispose()
  })

  test('AC3: a created todo is owned by the signed-in user', async ({ request, user }) => {
    const doc = await create(request, { title: 'Owned by A' })
    expect(ownerId(doc)).toBe(user!.id)
    const read = await request.get(`/api/todos/${doc.id}?depth=0`)
    expect(((await read.json()) as TodoDoc).owner).toBe(user!.id)
  })

  test('AC3: a client-supplied owner on create is ignored', async ({ request, user }) => {
    const doc = await create(request, { title: 'Tries to be B', owner: b.userId })
    expect(ownerId(doc)).toBe(user!.id)
    expect((await list(b.request)).map((t) => t.id)).not.toContain(doc.id)
  })

  test('AC3: owner cannot be changed by PATCH', async ({ request, user }) => {
    const doc = await create(request, { title: 'Stays with A' })
    const res = await request.patch(`/api/todos/${doc.id}`, { data: { owner: b.userId, title: 'Still A' } })
    expect(res.status()).toBe(200)
    expect(ownerId(((await res.json()) as { doc: TodoDoc }).doc)).toBe(user!.id)
    const read = await request.get(`/api/todos/${doc.id}?depth=0`)
    expect(((await read.json()) as TodoDoc).owner).toBe(user!.id)
    expect((await list(b.request)).map((t) => t.id)).not.toContain(doc.id)
  })

  test('AC3: the ownerless seed todo is not visible to anyone', async ({ request }) => {
    const id = ownerlessId()
    for (const client of [request, b.request]) {
      expect((await list(client)).map((t) => t.id)).not.toContain(id)
      expect((await list(client, '&where[title][equals]=Ownerless%20seed%20todo'))).toHaveLength(0)
      expect(DENIED).toContain((await client.get(`/api/todos/${id}`)).status())
      expect(DENIED).toContain((await client.patch(`/api/todos/${id}`, { data: { title: 'Taken' } })).status())
      expect(DENIED).toContain((await client.delete(`/api/todos/${id}`)).status())
    }
    const anonById = await anon.get(`/api/todos/${id}`)
    expect([401, 403, 404]).toContain(anonById.status())
  })

  test('AC4: signed-out clients cannot create, list or read todos', async ({ request }) => {
    const mine = await create(request, { title: 'A private' })

    const created = await anon.post('/api/todos', { data: { title: 'Anon todo' } })
    expect([401, 403]).toContain(created.status())
    expect(((await created.json()) as { doc?: unknown }).doc).toBeUndefined()

    const listed = await anon.get('/api/todos')
    if (listed.status() !== 403) {
      expect(listed.status()).toBe(200)
      expect(((await listed.json()) as { docs: unknown[] }).docs).toHaveLength(0)
    }
    expect([401, 403, 404]).toContain((await anon.get(`/api/todos/${mine.id}`)).status())
    expect([401, 403, 404]).toContain((await anon.patch(`/api/todos/${mine.id}`, { data: { title: 'x' } })).status())
    expect([401, 403, 404]).toContain((await anon.delete(`/api/todos/${mine.id}`)).status())
    const after = await list(request)
    expect(after.find((t) => t.id === mine.id)?.title).toBe('A private')
  })

  test("AC4: filtering by another user's owner id returns no todos", async ({ request }) => {
    await create(b.request, { title: 'B secret' })
    await create(request, { title: 'A own' })
    expect(await list(request, `&where[owner][equals]=${b.userId}`)).toHaveLength(0)
    expect(await list(request, `&where[title][equals]=B%20secret`)).toHaveLength(0)
    expect(await list(request, `&where[owner.email][equals]=${encodeURIComponent(b.creds.email)}`)).toHaveLength(0)
  })

  test('AC4: depth=1 populates only the requester and never hash or salt', async ({ request, user }) => {
    await create(request, { title: 'A populated' })
    await create(b.request, { title: 'B populated' })
    const res = await request.get('/api/todos?depth=1&limit=0')
    expect(res.status()).toBe(200)
    const text = await res.text()
    const docs = (JSON.parse(text) as { docs: TodoDoc[] }).docs
    expect(docs.length).toBeGreaterThan(0)
    for (const doc of docs) {
      expect(doc.owner).toEqual(expect.objectContaining({ id: user!.id, email: user!.email }))
    }
    expect(text).not.toContain('"hash"')
    expect(text).not.toContain('"salt"')
    expect(text).not.toContain(b.creds.email)
  })

  test("AC4: users cannot read, update or delete another user's record", async ({ request, user }) => {
    expect(DENIED).toContain((await request.get(`/api/users/${b.userId}`)).status())
    expect(DENIED).toContain((await request.patch(`/api/users/${b.userId}`, { data: { email: 'taken@example.test' } })).status())
    expect(DENIED).toContain((await request.delete(`/api/users/${b.userId}`)).status())

    const users = await request.get('/api/users?limit=0')
    expect(users.status()).toBe(200)
    const docs = ((await users.json()) as { docs: { id: number; email: string }[] }).docs
    expect(docs.map((u) => u.id)).toEqual([user!.id])

    const me = await b.request.get('/api/users/me')
    expect(((await me.json()) as { user: { id: number; email: string } }).user).toEqual(
      expect.objectContaining({ id: b.userId, email: b.creds.email }),
    )
  })

  test("AC5: user B cannot list user A's todos", async ({ request }) => {
    const a1 = await create(request, { title: 'A one' })
    const a2 = await create(request, { title: 'A two', dueDate: '2026-11-14' })
    const b1 = await create(b.request, { title: 'B one' })
    const bIds = (await list(b.request)).map((t) => t.id)
    expect(bIds).toEqual([b1.id])
    expect(bIds).not.toContain(a1.id)
    expect(bIds).not.toContain(a2.id)
    expect((await list(request)).map((t) => t.id).sort()).toEqual([a1.id, a2.id].sort())
  })

  test("AC5: user B cannot read user A's todo by id", async ({ request }) => {
    const a1 = await create(request, { title: 'A by id' })
    expect(DENIED).toContain((await b.request.get(`/api/todos/${a1.id}`)).status())
  })

  test("AC5: user B cannot update user A's todo", async ({ request }) => {
    const a1 = await create(request, { title: 'A original' })
    const res = await b.request.patch(`/api/todos/${a1.id}`, { data: { title: 'B was here', completed: true } })
    expect(DENIED).toContain(res.status())
    const read = (await (await request.get(`/api/todos/${a1.id}`)).json()) as TodoDoc
    expect(read.title).toBe('A original')
    expect(Boolean(read.completed)).toBe(false)
  })

  test("AC5: user B cannot delete user A's todo", async ({ request }) => {
    const a1 = await create(request, { title: 'A keeps this' })
    expect(DENIED).toContain((await b.request.delete(`/api/todos/${a1.id}`)).status())
    expect((await request.get(`/api/todos/${a1.id}`)).status()).toBe(200)
  })

  test("AC5: bulk PATCH and DELETE by user B leave user A's todos untouched", async ({ request }) => {
    const a1 = await create(request, { title: 'A bulk one' })
    const a2 = await create(request, { title: 'A bulk two' })
    const b1 = await create(b.request, { title: 'B bulk' })

    const patched = await b.request.patch('/api/todos?where[id][exists]=true', { data: { completed: true, title: 'Bulk' } })
    expect(patched.status()).toBeLessThan(500)
    const bAfterPatch = await list(b.request)
    expect(bAfterPatch.find((t) => t.id === b1.id)?.completed).toBe(true)
    let mine = await list(request)
    expect(mine.map((t) => [t.title, Boolean(t.completed)]).sort()).toEqual([
      ['A bulk one', false],
      ['A bulk two', false],
    ])

    const deleted = await b.request.delete('/api/todos?where[id][exists]=true')
    expect(deleted.status()).toBeLessThan(500)
    expect(await list(b.request)).toHaveLength(0)
    mine = await list(request)
    expect(mine.map((t) => t.id).sort()).toEqual([a1.id, a2.id].sort())
  })
})
