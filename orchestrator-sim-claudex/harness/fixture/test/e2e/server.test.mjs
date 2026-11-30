import { test } from 'node:test'
import assert from 'node:assert/strict'
import { start } from '../../src/server.mjs'

async function get(path) {
  const server = await start()
  try {
    const { port } = server.address()
    const res = await fetch(`http://localhost:${port}${path}`)
    assert.equal(res.status, 200)
    return await res.text()
  } finally {
    server.close()
  }
}

test('GET /greet answers over HTTP', async () => {
  const server = await start()
  const { port } = server.address()
  const res = await fetch(`http://localhost:${port}/greet?name=Ada`)
  assert.equal(res.status, 200)
  assert.equal(await res.text(), 'Hello, Ada!')
  server.close()
})

const greetings = [
  ['/greet?name=Ada&lang=fr', 'Bonjour, Ada!'],
  ['/greet?name=Ada', 'Hello, Ada!'],
  ['/greet?name=Ada&lang=xx', 'Hello, Ada!'],
  ['/greet?name=Ada&lang=', 'Hello, Ada!'],
  ['/greet?name=Ada&lang=FR', 'Hello, Ada!'],
  ['/greet?name=Ada&lang=%20fr', 'Hello, Ada!'],
  ['/greet?lang=fr', 'Bonjour, world!'],
  ['/greet?name=Ada&lang=fr&lang=en', 'Bonjour, Ada!'],
  ['/greet?name=%C3%89lodie&lang=fr', 'Bonjour, Élodie!'],
  ['/greet?name=Ada&lang=__proto__', 'Hello, Ada!'],
]

for (const [path, greeting] of greetings) {
  test(`GET ${path} returns ${greeting}`, async () => {
    assert.equal(await get(path), greeting)
  })
}
