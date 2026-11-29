// Renders eval/SCORECARD.md from history.json, e2e.json (Playwright JSON reporter) and lighthouse/*.json.
// Usage: bun scripts/eval/scorecard.ts <evalDir>   (evalDir holds history.json, e2e.json, lighthouse/)
import { existsSync, readdirSync, readFileSync } from 'fs'
import { join } from 'path'

const dir = process.argv[2]
const read = (p: string) => (existsSync(p) ? JSON.parse(readFileSync(p, 'utf8')) : null)
const h = read(join(dir, 'history.json'))
const e2e = read(join(dir, 'e2e.json'))
const out: string[] = []
out.push('# Eval scorecard', '')
out.push(`Generated ${new Date().toISOString()} by \`.archon/workflows/bengine/eval.yaml\` (Archon run \`${process.env.WORKFLOW_ID || 'n/a'}\`).`)
out.push(`Source: Archon run history \`${h?.db}\` (workflow \`${h?.workflow}\`), run artifacts, Playwright JSON report, Lighthouse JSON. All numbers are measured; none are estimates.`, '')

// Journeys
out.push('## Playwright journeys (against a local production build of `simulation/claude`)', '')
if (e2e) {
  const rows: string[] = []
  const walk = (s: any, file = '') => {
    for (const sp of s.specs || []) for (const t of sp.tests || []) {
      const r = t.results?.[t.results.length - 1] || {}
      rows.push(`| ${t.projectName} | ${(s.file || file)} › ${sp.title} | ${r.status || t.status} | ${((r.duration || 0) / 1000).toFixed(1)} |`)
    }
    for (const c of s.suites || []) walk(c, s.file || file)
  }
  for (const s of e2e.suites || []) walk(s)
  const st = e2e.stats || {}
  out.push(`Totals: expected ${st.expected ?? '?'}, unexpected (failed) ${st.unexpected ?? '?'}, flaky ${st.flaky ?? '?'}, skipped ${st.skipped ?? '?'}; duration ${((st.duration || 0) / 1000).toFixed(1)}s.`, '')
  out.push('| Project | Test | Status | Seconds |', '|---|---|---|---|', ...rows, '')
} else out.push('No Playwright report found.', '')

// Lighthouse
out.push('## Lighthouse', '')
const lhDir = join(dir, 'lighthouse')
if (existsSync(lhDir) && readdirSync(lhDir).length) {
  out.push('| Page | Form factor | Performance | Accessibility | Best practices |', '|---|---|---|---|---|')
  for (const f of readdirSync(lhDir).filter((x) => x.endsWith('.json')).sort()) {
    const r = read(join(lhDir, f))
    const c = r?.categories || {}
    const pct = (x: any) => (x?.score == null ? 'n/a' : Math.round(x.score * 100))
    out.push(`| ${r?.finalDisplayedUrl || f} | ${r?.configSettings?.formFactor} | ${pct(c.performance)} | ${pct(c.accessibility)} | ${pct(c['best-practices'])} |`)
  }
  out.push('')
} else out.push('Lighthouse did not run.', '')

// Build engine metrics
out.push('## Build engine, per feature (from Archon run history)', '')
out.push('One row per Archon run. A feature can need several runs: a harness failure, or `bengine-ship` re-running only the checks/review/PR tail.', '')
out.push('| Feature | Run | Workflow | Status | Steps run | Implement iterations | Fix rounds | Review rounds | Failed checks (all rounds) | Wall time (min) | Agent cost (USD) |')
out.push('|---|---|---|---|---|---|---|---|---|---|---|')
for (const f of h?.features || []) {
  if (f.issue === 'other') continue
  for (const a of f.attempts) {
    out.push(`| ${f.issue} ${f.title} | \`${a.runId.slice(0, 8)}\` | ${a.workflow} | ${a.status} | ${a.stepsRun} | ${a.implementIterations} | ${a.fixRounds} | ${a.reviewRounds} | ${a.failedChecks.join(', ') || 'none'} | ${a.wallSeconds == null ? 'running' : (a.wallSeconds / 60).toFixed(1)} | ${a.costUsd.toFixed(2)} |`)
  }
}
out.push('', '### Totals per feature', '', '| Feature | Runs | Steps run | Fix rounds | Failed check runs | Agent cost (USD) |', '|---|---|---|---|---|---|')
for (const f of h?.features || []) {
  if (f.issue === 'other') continue
  const sum = (k: string) => f.attempts.reduce((a: number, x: any) => a + (x[k] || 0), 0)
  const failedRuns = f.attempts.reduce((a: number, x: any) => a + x.checkRuns.filter((c: any) => !c.ok).length, 0)
  out.push(`| ${f.issue} ${f.title} | ${f.attempts.length} | ${sum('stepsRun')} | ${sum('fixRounds')} | ${failedRuns} | ${sum('costUsd').toFixed(2)} |`)
}
out.push('', '### Time per step (seconds; gate rows are time spent waiting for the simulated human)', '')
for (const f of h?.features || []) {
  if (f.issue === 'other') continue
  for (const a of f.attempts) {
    if (!Object.keys(a.steps).length) continue
    out.push(`**${f.issue} ${f.title}**, run \`${a.runId}\` (${a.workflow})`, '', '| Step | Runs | Seconds | Cost (USD) | Last state |', '|---|---|---|---|---|')
    for (const [k, s] of Object.entries<any>(a.steps)) out.push(`| ${k} | ${s.runs} | ${s.seconds} | ${s.costUsd.toFixed(2)} | ${s.state} |`)
    out.push('')
  }
}
console.log(out.join('\n'))
