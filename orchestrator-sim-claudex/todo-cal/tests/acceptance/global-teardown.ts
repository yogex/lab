import fs from 'node:fs'
import path from 'node:path'
// Totals the access-matrix log into test-results/access-matrix.json (or -observed.json).
export default function globalTeardown() {
  const src = path.resolve('test-results', 'access-matrix.jsonl')
  if (!fs.existsSync(src)) return
  const rows = fs.readFileSync(src, 'utf8').split('\n').filter(Boolean).map((l) => JSON.parse(l))
  const combos = rows.filter((r) => r.kind === 'combination')
  const own = rows.filter((r) => r.kind === 'ownership')
  const failed = combos.filter((r) => !r.pass)
  const report = {
    combinations: combos.length, passed: combos.length - failed.length, failed: failed.length,
    ownership_checks: own.length, ownership_failed: own.filter((o) => !o.ok).length,
    failures: failed, ownership: own, results: combos,
  }
  const out = path.resolve('test-results', process.env.MATRIX_OBSERVE === '1' ? 'access-matrix-observed.json' : 'access-matrix.json')
  fs.writeFileSync(out, JSON.stringify(report, null, 2))
  console.log(`access-matrix: ${report.combinations} combinations, ${report.passed} passed, ${report.failed} failed; ownership ${own.length - report.ownership_failed}/${own.length} passed`)
}
