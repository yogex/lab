// Access matrix (issue #56, W2). Protected acceptance test. See matrix.ts for how outcomes are judged.
// MATRIX_OBSERVE=1 records actual outcomes to test-results/access-matrix-observed.json without failing
// on mismatches (for drafting expected.json; the owner approves it). Missing entries still fail.
import fs from 'node:fs'
import path from 'node:path'
import { expect, test } from '@playwright/test'
import {
  CALLERS, CHANNELS, OPERATIONS, collectionSlugs, expectedFor, matches, ownershipCase, resetWorld, runCase,
  type Expected,
} from './matrix'

const expected: Expected = JSON.parse(fs.readFileSync(path.join(import.meta.dirname, 'expected.json'), 'utf8'))
const slugs = await collectionSlugs()   // read from the Payload config at test time
const observe = process.env.MATRIX_OBSERVE === '1'
// Results go to a JSONL file (Playwright restarts its worker after a failed test, losing memory);
// global-teardown.ts totals them into test-results/access-matrix.json.
const log = (row: object) => fs.appendFileSync(path.resolve('test-results', 'access-matrix.jsonl'), JSON.stringify(row) + '\n')

test.beforeAll(async ({ request }) => { await resetWorld(request) })

for (const slug of slugs) {
  const spec = expected.collections[slug]
  test(`${slug}: has an entry in expected.json`, () => {
    expect(spec, `collection "${slug}" has no entry in access-matrix/expected.json`).toBeTruthy()
  })
  if (!spec) continue
  for (const op of OPERATIONS) for (const channel of CHANNELS) {
    test(`${slug} ${op} ${channel}: has expected outcomes for every caller`, () => {
      const missing = CALLERS.filter((c) => expectedFor(spec, op, channel, c) === undefined)
      expect(missing, `${slug} ${op} ${channel}: no expected outcome for ${missing.join(', ')}`).toEqual([])
    })
    for (const caller of CALLERS) {
      test(`${slug} ${op} ${caller} ${channel}`, async ({ request }) => {
        const want = expectedFor(spec, op, channel, caller)
        const r = await runCase(request, slug, spec, op, caller, channel)
        const pass = matches(want, r.actual)
        log({ kind: 'combination', ...r, expected: want ?? null, pass })
        if (slug === 'users') await resetWorld(request)   // users cases change the accounts themselves
        if (!observe) expect(pass, `${slug} ${op} ${caller} ${channel}: expected ${want}, got ${r.actual} (${r.detail ?? ''})`).toBe(true)
      })
    }
  }
  if (spec.owner_field) for (const op of ['create', 'update'] as const) for (const channel of CHANNELS) {
    test(`${slug} ownership ${op} ${channel}: another user's id stores the caller's id`, async ({ request }) => {
      const o = await ownershipCase(request, slug, spec, op, channel)
      log({ kind: 'ownership', name: `${slug} ${op} ${channel}`, ...o })
      expect(o.ok, o.detail).toBe(true)
    })
  }
}
