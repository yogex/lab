import { createServer } from 'node:http'
import { greet } from './greet.mjs'

export function start(port = 0) {
  const server = createServer((req, res) => {
    const url = new URL(req.url, 'http://localhost')
    if (url.pathname === '/greet') {
      res.writeHead(200, { 'content-type': 'text/plain' })
      res.end(greet(url.searchParams.get('name') || 'world', url.searchParams.get('lang')))
      return
    }
    res.writeHead(404).end()
  })
  return new Promise((resolve) => server.listen(port, () => resolve(server)))
}
