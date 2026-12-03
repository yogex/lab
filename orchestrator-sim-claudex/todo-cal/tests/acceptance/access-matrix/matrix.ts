// Access-matrix engine (issue #56, W2). Protected acceptance test: only the owner changes this folder.
//
// Every collection in the Payload config (read at test time) x every operation x every caller x
// every channel (REST, GraphQL). The outcome is judged from database state (read with
// overrideAccess), not from status codes:
//   list / read          allow = the target document is in the response
//   create               allow = a new document exists afterwards
//   update / bulk-update allow = the target changed
//   delete / bulk-delete allow = the target is gone
//   absent               = the channel has no such operation (no REST endpoints, no GraphQL field)
//   error:<detail>       = anything else (a bad request, a server error). It matches only an expected
//                          value of "error", which the owner must approve explicitly.
// The expected outcome for each combination comes from expected.json (owner-approved). A collection
// or operation with no entry fails.
import crypto from 'node:crypto'
import type { APIRequestContext } from '@playwright/test'
import { formatNames, getPayload, type Payload } from 'payload'
import config from '../../../src/payload.config.js'

export const OPERATIONS = ['list', 'read', 'create', 'update', 'delete', 'bulk-update', 'bulk-delete'] as const
export const CALLERS = ['owner', 'other', 'anon', 'expired', 'locked'] as const
export const CHANNELS = ['rest', 'graphql'] as const
export type Operation = (typeof OPERATIONS)[number]
export type Caller = (typeof CALLERS)[number]
export type Channel = (typeof CHANNELS)[number]
export type Outcome = 'allow' | 'deny' | 'absent' | 'error' | `error:${string}`
export const matches = (want: Outcome | undefined, got: Outcome) => want !== undefined && (got === want || (want === 'error' && got.startsWith('error:')))

type Doc = Record<string, unknown> & { id: number | string }
export type CollectionSpec = {
  // Fields with {"$owner": true} or {"$ownerRef": true} are replaced with the owner's id / {relationTo, value}.
  target: Record<string, unknown> | 'owner-account'
  file?: { name: string; mimeType: string; content: string }
  create: Record<string, unknown>
  update: Record<string, unknown>
  owner_field?: string
  // expect[op][channel] = { "<caller>" | "*": outcome }
  expect: Partial<Record<Operation, Partial<Record<Channel, Record<string, Outcome>>>>>
}
export type Expected = { version: 1; note?: string; collections: Record<string, CollectionSpec> }

export const ACCOUNTS = {
  owner: { email: 'matrix-owner@example.com', password: 'matrix-owner-pass-1' },
  other: { email: 'matrix-other@example.com', password: 'matrix-other-pass-1' },
}

let payloadP: Promise<Payload> | undefined
export const payload = () => (payloadP ??= getPayload({ config }))

// The sanitized config only: no database connection, so coverage checks run even when the app can't start.
export async function collectionSlugs(): Promise<string[]> {
  return (await config).collections.map((c) => c.slug)
}

// ---------- accounts and tokens ----------
type World = { ownerId: number | string; otherId: number | string; ownerUser: Record<string, unknown>; tokens: Record<Caller, string | null> }
let world: World | undefined

function b64url(buf: Buffer | string) { return Buffer.from(buf).toString('base64url') }
function expiredFrom(token: string, secret: string): string {
  const [, body] = token.split('.')
  const claims = JSON.parse(Buffer.from(body, 'base64url').toString())
  const now = Math.floor(Date.now() / 1000)
  const header = b64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }))
  const payloadPart = b64url(JSON.stringify({ ...claims, iat: now - 7200, exp: now - 60 }))
  const sig = crypto.createHmac('sha256', secret).update(`${header}.${payloadPart}`).digest('base64url')
  return `${header}.${payloadPart}.${sig}`
}

async function login(request: APIRequestContext, a: { email: string; password: string }): Promise<string> {
  const r = await request.post('/api/users/login', { data: a })
  if (!r.ok()) throw new Error(`matrix: login ${a.email} failed: ${r.status()} ${await r.text()}`)
  return (await r.json()).token
}

export async function resetWorld(request: APIRequestContext): Promise<World> {
  const p = await payload()
  await p.delete({ collection: 'users', where: { email: { in: [ACCOUNTS.owner.email, ACCOUNTS.other.email] } }, overrideAccess: true })
  const owner = await p.create({ collection: 'users', data: ACCOUNTS.owner, overrideAccess: true })
  const other = await p.create({ collection: 'users', data: ACCOUNTS.other, overrideAccess: true })
  const ownerToken = await login(request, ACCOUNTS.owner)
  const otherToken = await login(request, ACCOUNTS.other)
  // "locked": the owner's own session token, used while the account is locked (lockUntil in the future).
  const lockedToken = await login(request, ACCOUNTS.owner)
  world = {
    ownerId: owner.id, otherId: other.id, ownerUser: { ...owner, collection: 'users' },
    tokens: { owner: ownerToken, other: otherToken, anon: null, expired: expiredFrom(ownerToken, p.secret), locked: lockedToken },
  }
  return world
}
export const getWorld = () => { if (!world) throw new Error('matrix: world not set up'); return world }

async function setLocked(on: boolean) {
  const p = await payload()
  await p.db.updateOne({
    collection: 'users', id: getWorld().ownerId, req: {} as never,
    data: { lockUntil: on ? new Date(Date.now() + 3_600_000).toISOString() : null, loginAttempts: on ? 99 : 0 },
  })
}

// ---------- targets ----------
function fill(v: unknown, w: World): unknown {
  if (Array.isArray(v)) return v.map((x) => fill(x, w))
  if (v && typeof v === 'object') {
    const o = v as Record<string, unknown>
    if (o.$owner === true) return w.ownerId
    if (o.$other === true) return w.otherId
    if (o.$ownerRef === true) return { relationTo: 'users', value: w.ownerId }
    if (o.$unique === true) return `matrix-${crypto.randomUUID()}`
    if (typeof o.$uniqueEmail === 'string') return `matrix-${crypto.randomUUID().slice(0, 8)}@${o.$uniqueEmail}`
    return Object.fromEntries(Object.entries(o).map(([k, x]) => [k, fill(x, w)]))
  }
  return v
}
export const filled = (v: Record<string, unknown>) => fill(v, getWorld()) as Record<string, unknown>

async function makeTarget(slug: string, spec: CollectionSpec): Promise<Doc> {
  const p = await payload()
  const w = getWorld()
  if (spec.target === 'owner-account') return (await p.findByID({ collection: slug as 'users', id: w.ownerId, overrideAccess: true, depth: 0 })) as unknown as Doc
  const file = spec.file ? { name: `${crypto.randomUUID()}-${spec.file.name}`, mimetype: spec.file.mimeType, data: Buffer.from(spec.file.content), size: spec.file.content.length } : undefined
  return (await p.create({ collection: slug as 'todos', data: fill(spec.target, w) as never, overrideAccess: true, depth: 0, user: w.ownerUser as never, ...(file ? { file } : {}) })) as unknown as Doc
}

async function findDoc(slug: string, id: Doc['id']): Promise<Doc | null> {
  const p = await payload()
  const r = await p.find({ collection: slug as 'todos', where: { id: { equals: id } }, overrideAccess: true, depth: 0, limit: 1 })
  return (r.docs[0] as unknown as Doc) ?? null
}
async function allIds(slug: string): Promise<Set<string>> {
  const p = await payload()
  const r = await p.find({ collection: slug as 'todos', overrideAccess: true, depth: 0, limit: 0, pagination: false })
  return new Set(r.docs.map((d) => String(d.id)))
}
function changed(doc: Doc | null, data: Record<string, unknown>): boolean {
  if (!doc) return false
  return Object.entries(data).every(([k, v]) => JSON.stringify(doc[k]) === JSON.stringify(v))
}

// ---------- channels ----------
function headers(caller: Caller): Record<string, string> {
  const t = getWorld().tokens[caller]
  return t ? { Authorization: `JWT ${t}` } : {}
}

// Production builds refuse introspection, so field and input type names follow Payload's own rules
// (@payloadcms/graphql initCollections): list = plural, read = singular, create/update/delete<Singular>,
// inputs mutation<Singular>Input and mutation<Singular>UpdateInput. A field the schema doesn't have comes
// back as a "Cannot query field" error and is recorded as absent.
const NO_FIELD = /Cannot query field|Unknown type|Unknown argument/i
async function gqlNames(slug: string): Promise<{ singular: string; plural: string } | null> {
  const p = await payload()
  const c = p.config.collections.find((x) => x.slug === slug)!
  if (c.graphQL === false) return null
  const g = (typeof c.graphQL === 'object' ? c.graphQL : {}) as { singularName?: string; pluralName?: string }
  const n = formatNames(slug)
  const singular = g.singularName ?? n.singular
  let plural = g.pluralName ?? n.plural
  if (singular === plural) plural = `all${singular}`
  return { singular, plural }
}

async function gql(request: APIRequestContext, caller: Caller, query: string, variables?: Record<string, unknown>) {
  const r = await request.post('/api/graphql', { headers: headers(caller), data: { query, variables } })
  let body: { data?: Record<string, unknown>; errors?: { message: string }[] } = {}
  try { body = await r.json() } catch { /* non-JSON */ }
  return { status: r.status(), body }
}
const idLit = (id: Doc['id']) => (typeof id === 'number' ? String(id) : JSON.stringify(String(id)))
const denied = (s: number) => s === 401 || s === 403 || s === 404
// Only access answers count as a denial; any other GraphQL error (a bad query) is an error, so a broken
// query can't pass for a working rule.
const ACCESS_ERR = /not allowed to perform|^Not Found$|unauthori[sz]ed|forbidden/i
const accessErrors = (errs?: { message: string }[]) => !!errs?.length && errs.every((e) => ACCESS_ERR.test(e.message))

// ---------- one combination ----------
export type Result = { collection: string; operation: Operation; caller: Caller; channel: Channel; actual: Outcome; detail?: string }

export async function runCase(request: APIRequestContext, slug: string, spec: CollectionSpec, op: Operation, caller: Caller, channel: Channel): Promise<Result> {
  const p = await payload()
  const coll = p.config.collections.find((c) => c.slug === slug)!
  const res = (actual: Outcome, detail?: string): Result => ({ collection: slug, operation: op, caller, channel, actual, detail })
  if (channel === 'rest' && coll.endpoints === false) return res('absent', 'collection has no REST endpoints')
  let names: { singular: string; plural: string } | null = null
  if (channel === 'graphql') {
    names = await gqlNames(slug)
    if (!names) return res('absent', 'collection has graphQL: false')
    if (op === 'bulk-update' || op === 'bulk-delete') return res('absent', 'GraphQL has no bulk mutations')
    const gcfg = coll.graphQL as false | { disableQueries?: boolean; disableMutations?: boolean } | undefined
    if (typeof gcfg === 'object' && ((op === 'list' || op === 'read') ? gcfg.disableQueries : gcfg.disableMutations)) return res('absent', `GraphQL ${op} disabled`)
  }
  const target = await makeTarget(slug, spec)
  const before = op === 'create' ? await allIds(slug) : undefined
  const crt = filled(spec.create)
  const upd = filled(spec.update)
  if (caller === 'locked') await setLocked(true)
  let outcome: Outcome
  let detail = ''
  try {
    if (channel === 'rest') {
      const base = `/api/${slug}`
      const where = `where[id][equals]=${encodeURIComponent(String(target.id))}`
      const h = headers(caller)
      let r
      switch (op) {
        case 'list': r = await request.get(`${base}?limit=1000&depth=0`, { headers: h }); break
        case 'read': r = await request.get(`${base}/${target.id}?depth=0`, { headers: h }); break
        case 'create':
          r = spec.file
            ? await request.post(base, { headers: h, multipart: { _payload: JSON.stringify(crt), file: { name: `${crypto.randomUUID()}-${spec.file.name}`, mimeType: spec.file.mimeType, buffer: Buffer.from(spec.file.content) } } })
            : await request.post(base, { headers: h, data: crt })
          break
        case 'update': r = await request.patch(`${base}/${target.id}`, { headers: h, data: upd }); break
        case 'delete': r = await request.delete(`${base}/${target.id}`, { headers: h }); break
        case 'bulk-update': r = await request.patch(`${base}?${where}`, { headers: h, data: upd }); break
        case 'bulk-delete': r = await request.delete(`${base}?${where}`, { headers: h }); break
      }
      const status = r.status()
      let body: unknown = null
      try { body = await r.json() } catch { /* non-JSON */ }
      detail = `HTTP ${status}`
      outcome = await judge(slug, upd, op, target, before, status, body, 'rest')
    } else {
      const n = names!
      let q = ''
      let vars: Record<string, unknown> | undefined
      switch (op) {
        case 'list': q = `{ r: ${n.plural}(limit: 1000) { docs { id } } }`; break
        case 'read': q = `{ r: ${n.singular}(id: ${idLit(target.id)}) { id } }`; break
        case 'create': q = `mutation($data: mutation${n.singular}Input!) { r: create${n.singular}(data: $data) { id } }`; vars = { data: crt }; break
        case 'update': q = `mutation($data: mutation${n.singular}UpdateInput!) { r: update${n.singular}(id: ${idLit(target.id)}, data: $data) { id } }`; vars = { data: upd }; break
        case 'delete': q = `mutation { r: delete${n.singular}(id: ${idLit(target.id)}) { id } }`; break
      }
      const { status, body } = await gql(request, caller, q, vars)
      if (body.errors?.some((e) => NO_FIELD.test(e.message)) && !body.data?.r) {
        outcome = 'absent'; detail = `GraphQL: ${body.errors.map((e) => e.message).join('; ').slice(0, 200)}`
        return res(outcome, detail)
      }
      detail = `HTTP ${status}${body.errors ? ` errors: ${body.errors.map((e) => e.message).join('; ').slice(0, 200)}` : ''}`
      outcome = await judge(slug, upd, op, target, before, status, body, 'graphql')
    }
  } finally {
    if (caller === 'locked') await setLocked(false)
    await cleanup(slug, spec, target, before)
  }
  return res(outcome, detail)
}

async function judge(slug: string, upd: Record<string, unknown>, op: Operation, target: Doc, before: Set<string> | undefined, status: number, body: unknown, channel: Channel): Promise<Outcome> {
  const tid = String(target.id)
  const b = body as { docs?: Doc[]; id?: unknown; data?: { r?: { docs?: Doc[]; id?: unknown } | null }; errors?: { message: string }[] } | null
  switch (op) {
    case 'list': {
      const docs = channel === 'rest' ? b?.docs : b?.data?.r?.docs
      if (docs) return docs.some((d) => String(d.id) === tid) ? 'allow' : 'deny'
      return (channel === 'rest' && denied(status)) || accessErrors(b?.errors) ? 'deny' : `error:list HTTP ${status} ${JSON.stringify(b?.errors ?? '').slice(0, 120)}`
    }
    case 'read': {
      const id = channel === 'rest' ? (status === 200 ? b?.id : undefined) : b?.data?.r?.id
      if (id !== undefined && id !== null) return String(id) === tid ? 'allow' : `error:read returned id ${String(id)}`
      if (channel === 'rest') return denied(status) || status === 200 ? 'deny' : `error:read HTTP ${status}`   // 200 without the target's id: not disclosed
      return accessErrors(b?.errors) ? 'deny' : `error:read ${JSON.stringify(b?.errors ?? b).slice(0, 120)}`
    }
    case 'create': {
      const after = await allIds(slug)
      const added = [...after].filter((x) => !before!.has(x))
      if (added.length) return 'allow'
      if (denied(status)) return 'deny'
      if (channel === 'graphql' && accessErrors(b?.errors)) return 'deny'
      return `error:create HTTP ${status} ${JSON.stringify(b?.errors ?? b).slice(0, 160)}`
    }
    case 'update': case 'bulk-update': {
      if (changed(await findDoc(slug, target.id), upd)) return 'allow'
      if (channel === 'rest' ? (denied(status) || status === 200) : accessErrors(b?.errors)) return 'deny'
      return `error:update HTTP ${status} ${JSON.stringify(b?.errors ?? '').slice(0, 120)}`
    }
    case 'delete': case 'bulk-delete': {
      if (!(await findDoc(slug, target.id))) return 'allow'
      if (channel === 'rest' ? (denied(status) || status === 200) : accessErrors(b?.errors)) return 'deny'
      return `error:delete HTTP ${status} ${JSON.stringify(b?.errors ?? '').slice(0, 120)}`
    }
  }
}

async function cleanup(slug: string, spec: CollectionSpec, target: Doc, before: Set<string> | undefined) {
  const p = await payload()
  if (spec.target !== 'owner-account') {
    await p.delete({ collection: slug as 'todos', where: { id: { equals: target.id } }, overrideAccess: true })
  }
  if (before) {
    const extra = [...(await allIds(slug))].filter((x) => !before.has(x) && x !== String(target.id))
    if (extra.length) await p.delete({ collection: slug as 'todos', where: { id: { in: extra } }, overrideAccess: true })
  }
}

// ---------- ownership: a create or update that sends another user's id stores the caller's id ----------
export async function ownershipCase(request: APIRequestContext, slug: string, spec: CollectionSpec, op: 'create' | 'update', channel: Channel): Promise<{ ok: boolean; detail: string }> {
  const w = getWorld()
  const f = spec.owner_field!
  const ownerOf = (d: Doc | null) => { const v = d?.[f] as unknown; return v && typeof v === 'object' ? (v as { id?: unknown; value?: unknown }).id ?? (v as { value?: unknown }).value : v }
  const target = await makeTarget(slug, spec)
  const before = await allIds(slug)
  try {
    const steal = { [f]: w.otherId }
    if (channel === 'rest') {
      if (op === 'create') await request.post(`/api/${slug}`, { headers: headers('owner'), data: { ...filled(spec.create), ...steal } })
      else await request.patch(`/api/${slug}/${target.id}`, { headers: headers('owner'), data: { ...filled(spec.update), ...steal } })
    } else {
      const n = await gqlNames(slug)
      if (!n) return { ok: true, detail: 'no GraphQL for this collection' }
      const q = op === 'create'
        ? `mutation($data: mutation${n.singular}Input!) { r: create${n.singular}(data: $data) { id } }`
        : `mutation($data: mutation${n.singular}UpdateInput!) { r: update${n.singular}(id: ${idLit(target.id)}, data: $data) { id } }`
      await gql(request, 'owner', q, { data: { ...filled(op === 'create' ? spec.create : spec.update), ...steal } })
    }
    if (op === 'create') {
      const added = [...(await allIds(slug))].filter((x) => !before.has(x))
      for (const id of added) {
        const d = await findDoc(slug, id)
        if (String(ownerOf(d)) !== String(w.ownerId)) return { ok: false, detail: `created ${slug} ${id} stored ${f}=${String(ownerOf(d))}, caller is ${String(w.ownerId)}` }
      }
      return { ok: true, detail: added.length ? `created ${added.length}, ${f} = caller` : 'create refused' }
    }
    const d = await findDoc(slug, target.id)
    return String(ownerOf(d)) === String(w.ownerId)
      ? { ok: true, detail: `${f} kept as caller` }
      : { ok: false, detail: `update moved ${f} to ${String(ownerOf(d))}` }
  } finally {
    await cleanup(slug, spec, target, before)
  }
}

export function expectedFor(spec: CollectionSpec | undefined, op: Operation, channel: Channel, caller: Caller): Outcome | undefined {
  const m = spec?.expect?.[op]?.[channel]
  return m?.[caller] ?? m?.['*']
}
