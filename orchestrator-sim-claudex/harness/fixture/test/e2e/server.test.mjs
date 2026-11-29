import { test } from 'node:test'
import assert from 'node:assert/strict'
import { start } from '../../src/server.mjs'

test('GET /greet answers over HTTP', async () => {
  const server = await start()
  const { port } = server.address()
  const res = await fetch(`http://localhost:${port}/greet?name=Ada`)
  assert.equal(res.status, 200)
  assert.equal(await res.text(), 'Hello, Ada!')
  server.close()
})
