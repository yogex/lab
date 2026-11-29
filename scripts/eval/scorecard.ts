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
  const rows: { project: string; file: string; title: string; status: string; secs: number }[] = []
  const walk = (su: any, file = '') => {
    for (const sp of su.specs || []) for (const t of sp.tests || []) {
      const r = t.results?.[t.results.length - 1] || {}
      rows.push({ project: t.projectName, file: su.file || file, title: sp.title, status: r.status || t.status, secs: (r.duration || 0) / 1000 })
    }
    for (const c of su.suites || []) walk(c, su.file || file)
  }
  for (const su of e2e.suites || []) walk(su)
  const st = e2e.stats || {}
  out.push(`Totals: expected (passed) ${st.expected ?? '?'}, unexpected (failed) ${st.unexpected ?? '?'}, flaky ${st.flaky ?? '?'}, skipped ${st.skipped ?? '?'}; duration ${((st.duration || 0) / 1000).toFixed(1)}s. Projects: desktop (Desktop Chrome) and phone (Pixel 7, Chromium); WebKit runs only in CI.`, '')
  const key = (r: any) => `${r.file}|${r.project}`
  const g: Record<string, { n: number; pass: number; secs: number }> = {}
  for (const r of rows) { const k = key(r); g[k] ??= { n: 0, pass: 0, secs: 0 }; g[k].n++; if (r.status === 'passed') g[k].pass++; g[k].secs += r.secs }
  out.push('| Spec file | Project | Tests | Passed | Seconds |', '|---|---|---|---|---|')
  for (const k of Object.keys(g).sort()) { const [f, p] = k.split('|'); out.push(`| ${f} | ${p} | ${g[k].n} | ${g[k].pass} | ${g[k].secs.toFixed(1)} |`) }
  const bad = rows.filter((r) => r.status !== 'passed')
  out.push('', bad.length ? '**Failures:**' : 'No failing tests.', ...bad.map((r) => `- ${r.project} › ${r.file} › ${r.title} (${r.status})`), '')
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
out.push('Wall time includes gate waits and pauses (F3 includes a 3.5 h provider usage-limit pause). Active time = sum of non-gate step durations.', '')
out.push('| Feature | Run | Workflow | Status | Steps run | Implement iterations | Fix rounds | Review rounds | Failed local checks (all rounds) | Active (min) | Wall (min) | Agent cost (USD) |')
out.push('|---|---|---|---|---|---|---|---|---|---|---|---|')
for (const f of h?.features || []) {
  if (f.issue === 'other') continue
  for (const a of f.attempts) {
    out.push(`| ${f.issue} ${f.title} | \`${a.runId.slice(0, 8)}\` | ${a.workflow} | ${a.status} | ${a.stepsRun} | ${a.implementIterations} | ${a.fixRounds} | ${a.reviewRounds} | ${a.failedChecks.join(', ') || 'none'} | ${(a.activeSeconds / 60).toFixed(1)} | ${a.wallSeconds == null ? 'running' : (a.wallSeconds / 60).toFixed(1)} | ${a.costUsd.toFixed(2)} |`)
  }
}
out.push('', '### Totals per feature', '', '| Feature | Runs | Steps run | Fix rounds | Failed local check runs | Active (min) | Agent cost (USD) |', '|---|---|---|---|---|---|---|')
for (const f of h?.features || []) {
  if (f.issue === 'other') continue
  const sum = (k: string) => f.attempts.reduce((a: number, x: any) => a + (x[k] || 0), 0)
  const failedRuns = f.attempts.reduce((a: number, x: any) => a + x.checkRuns.filter((c: any) => !c.ok).length, 0)
  out.push(`| ${f.issue} ${f.title} | ${f.attempts.length} | ${sum('stepsRun')} | ${sum('fixRounds')} | ${failedRuns} | ${(sum('activeSeconds') / 60).toFixed(1)} | ${sum('costUsd').toFixed(2)} |`)
}
// CI results are not in Archon's history (Archon never sees GitHub Actions). The operator supplies them.
const ci = read(join(dir, 'ci-runs.json'))
out.push('', '### GitHub CI runs per PR (operator-supplied `ci-runs.json`; Archon cannot read CI)', '')
if (ci) {
  out.push('| Feature | PR | CI run | Head | Conclusion | Note |', '|---|---|---|---|---|---|')
  for (const c of ci) out.push(`| ${c.feature} | #${c.pr} | [${c.run}](https://github.com/yogex/lab/actions/runs/${c.run}) | ${c.head} | ${c.conclusion} | ${c.note || ''} |`)
} else out.push('No ci-runs.json supplied.')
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
