// Minimal lint: no leftover debugging or focused tests.
import { readdirSync, readFileSync, statSync } from 'node:fs'
import { join } from 'node:path'
const bad = [/\bdebugger\b/, /\btest\.only\b/, /console\.log\(/]
let failed = false
for (const dir of ['src', 'test']) walk(dir)
function walk(d) {
  for (const f of readdirSync(d)) {
    const p = join(d, f)
    if (statSync(p).isDirectory()) walk(p)
    else readFileSync(p, 'utf8').split('\n').forEach((l, i) => {
      if (bad.some((r) => r.test(l))) { console.error(`${p}:${i + 1}: ${l.trim()}`); failed = true }
    })
  }
}
process.exit(failed ? 1 : 0)
