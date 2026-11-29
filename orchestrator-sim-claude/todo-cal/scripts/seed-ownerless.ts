// E2E seed (F4 research.md R11): one todo with no owner, exactly like a row that
// existed before the `todos_owner` migration. `payload.db.create` goes straight to
// the database adapter, skipping hooks and validation (the `owner` validate rule
// correctly refuses an ownerless todo through `payload.create`).
// Run: pnpm payload run scripts/seed-ownerless.ts  (production mode: no dev schema push; scripts/e2e-server.sh does this)
import { mkdirSync, writeFileSync } from 'node:fs'
import path from 'node:path'

import { getPayload } from 'payload'

import config from '../src/payload.config'

const payload = await getPayload({ config })
const doc = await payload.db.create({
  collection: 'todos',
  data: {
    title: 'Ownerless seed todo',
    completed: false,
    // The 14th of the month fixed by `fixClock` (tests/e2e/helpers/layout.ts: 2026-11-14).
    dueDate: '2026-11-14',
  },
})
const out = path.resolve(process.cwd(), 'data/e2e-ownerless.json')
mkdirSync(path.dirname(out), { recursive: true })
writeFileSync(out, JSON.stringify({ id: doc.id }) + '\n')
console.log(`Seeded ownerless todo ${doc.id} → ${out}`)
process.exit(0)
