// Reads Archon's run history (SQLite) and the run artifacts, and prints per-feature metrics as JSON.
// Usage: bun scripts/eval/history.ts [--db ~/.archon/archon.db] [--workflow bengine-build]
import { Database } from 'bun:sqlite'
import { existsSync, readdirSync, readFileSync } from 'fs'
import { homedir } from 'os'
import { join } from 'path'

const arg = (k: string, d: string) => {
  const i = process.argv.indexOf(k)
  return i > -1 ? process.argv[i + 1] : d
}
const dbPath = arg('--db', join(homedir(), '.archon', 'archon.db'))
const workflows = arg('--workflow', 'bengine-build,bengine-ship,bengine-cifix').split(',')
const artifactsRoot = arg('--artifacts', join(homedir(), '.archon', 'workspaces', 'yogex', 'lab', 'artifacts', 'runs'))
const db = new Database(dbPath, { readonly: true })

type Run = { id: string; workflow_name: string; user_message: string; status: string; started_at: string; completed_at: string | null }
const runs = db
  .query(`select id, workflow_name, user_message, status, started_at, completed_at from remote_agent_workflow_runs where workflow_name in (${workflows.map(() => '?').join(',')}) order by started_at`)
  .all(...workflows) as Run[]

const ev = db.query(
  `select event_type, step_name, created_at, data from remote_agent_workflow_events where workflow_run_id = ? order by event_order`,
)
const parse = (s: string) => {
  try { return JSON.parse(s) } catch { return {} }
}
const secs = (a: string, b: string) => Math.round((Date.parse(b + 'Z') - Date.parse(a + 'Z')) / 1000)

function runMetrics(r: Run) {
  const events = ev.all(r.id) as { event_type: string; step_name: string; created_at: string; data: string }[]
  const steps: Record<string, { runs: number; seconds: number; costUsd: number; state: string }> = {}
  const started: Record<string, string> = {}
  let cost = 0
  const iterations: Record<string, number> = {}
  for (const e of events) {
    if (e.event_type === 'loop_iteration_started' && e.step_name) { const k = e.step_name.replace(/^ship__/, ''); iterations[k] = (iterations[k] || 0) + 1 }
    const d = parse(e.data)
    const id = e.step_name ? e.step_name.replace(/^ship__/, '') : e.step_name   // include: namespacing
    if (!id) continue
    if (e.event_type === 'node_started') started[id] = e.created_at
    if (['node_completed', 'node_failed', 'node_skipped'].includes(e.event_type)) {
      const s = (steps[id] ??= { runs: 0, seconds: 0, costUsd: 0, state: '' })
      if (e.event_type !== 'node_skipped') s.runs++
      s.state = e.event_type.replace('node_', '')
      const ms = d?.timing?.durationMs ?? d?.duration_ms
      s.seconds += ms != null ? Math.round(ms / 1000) : started[id] ? secs(started[id], e.created_at) : 0
      const c = d?.cost_usd ?? d?.spend?.costUsd?.value ?? 0
      s.costUsd += c
      cost += c
    }
    if (e.event_type === 'wait_started') started['wait:' + id] = e.created_at
    if (e.event_type === 'wait_answered' || e.event_type === 'wait_completed') {
      const s = (steps[id] ??= { runs: 0, seconds: 0, costUsd: 0, state: '' })
      if (e.event_type === 'wait_answered' && started['wait:' + id]) {
        s.runs++
        s.seconds += secs(started['wait:' + id], e.created_at)
        s.state = 'answered'
      }
    }
  }
  // check rounds from artifacts
  const dir = join(artifactsRoot, r.id, 'checks')
  const rounds: { round: string; ok: boolean; failed: string[] }[] = []
  if (existsSync(dir)) {
    for (const f of readdirSync(dir).filter((x) => x.startsWith('round-') && !x.endsWith('.txt')).sort()) {
      const p = join(dir, f, 'checks.json')
      if (!existsSync(p)) continue
      const j = parse(readFileSync(p, 'utf8'))
      rounds.push({ round: f, ok: !!j.ok, failed: (j.checks || []).filter((c: any) => c.status !== 'pass').map((c: any) => c.check) })
    }
  }
  // A fix round = one iteration of the `fix` loop (from Archon events); artifacts give the check results.
  const nodeSteps = Object.entries(steps).filter(([, s]) => s.runs > 0).length
  // cifix runs count as a fix round only if they actually ran (a refused launch has no steps)
  const fixRounds = (iterations['fix'] || 0) + (r.workflow_name === 'bengine-cifix' && steps['ci-fix']?.runs ? 1 : 0)
  const isGate = (k: string) => ['clarify-answer', 'spec-approval', 'pr', 'merge', 'open-issue'].includes(k)
  const activeSeconds = Object.entries(steps).filter(([k]) => !isGate(k)).reduce((a, [, s]) => a + s.seconds, 0)
  const gateSeconds = Object.entries(steps).filter(([k]) => isGate(k)).reduce((a, [, s]) => a + s.seconds, 0)
  return {
    runId: r.id,
    workflow: r.workflow_name,
    status: r.status,
    startedAt: r.started_at,
    completedAt: r.completed_at,
    wallSeconds: r.completed_at ? secs(r.started_at, r.completed_at) : null,
    stepsRun: nodeSteps,
    activeSeconds,
    gateSeconds,
    fixRounds,
    implementIterations: iterations['implement'] || 0,
    loopIterations: iterations,
    reviewRounds: steps['address']?.runs ? 2 : steps['review']?.runs ? 1 : 0,
    checkRuns: rounds,
    failedChecks: rounds.flatMap((x) => x.failed),
    costUsd: Math.round(cost * 100) / 100,
    steps,
  }
}

const byFeature: Record<string, any> = {}
for (const r of runs) {
  const m = /ISSUE #(\d+)/.exec(r.user_message || '')
  const key = m ? `#${m[1]}` : 'other'
  ;(byFeature[key] ??= { issue: key, title: (r.user_message || '').split('\n')[1] || '', attempts: [] }).attempts.push(runMetrics(r))
}
console.log(JSON.stringify({ db: dbPath, workflow: workflows.join(','), generatedAt: new Date().toISOString(), features: Object.values(byFeature) }, null, 2))
