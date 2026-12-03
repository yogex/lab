// Access-matrix coverage (issue #56, W2). Protected acceptance test. Needs no database or server, so it
// always runs: every collection in the Payload config (read at test time), every operation, channel and
// caller must have an expected outcome in expected.json. A new collection or operation without one fails.
import fs from 'node:fs'
import path from 'node:path'
import { expect, test } from '@playwright/test'
import { CALLERS, CHANNELS, OPERATIONS, collectionSlugs, expectedFor, type Expected } from './matrix'

const expected: Expected = JSON.parse(fs.readFileSync(path.join(import.meta.dirname, 'expected.json'), 'utf8'))
const slugs = await collectionSlugs()

for (const slug of slugs) {
  const spec = expected.collections[slug]
  test(`${slug}: has an entry in expected.json`, () => {
    expect(spec, `collection "${slug}" has no entry in access-matrix/expected.json`).toBeTruthy()
  })
  for (const op of OPERATIONS) for (const channel of CHANNELS) {
    test(`${slug} ${op} ${channel}: has expected outcomes for every caller`, () => {
      const missing = CALLERS.filter((c) => expectedFor(spec, op, channel, c) === undefined)
      expect(missing, `${slug} ${op} ${channel}: no expected outcome for ${missing.join(', ')}`).toEqual([])
    })
  }
}
