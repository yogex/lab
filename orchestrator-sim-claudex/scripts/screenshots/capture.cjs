// Takes proof screenshots of the built todo-cal app and writes a manifest with checksums.
// Adapted from orchestrator-sim-claude/scripts/screenshots/capture.cjs for this app's UI.
// Usage: node scripts/screenshots/capture.cjs <base|f4> <appDir> <outDir> [port]
//   base: F1-F3 app (no sign-in). Seeds sample todos through the API.
//   f4:   F4 app (sign-in). Two throwaway users; also checks cross-user access through the REST API.
// The app must already be built (pnpm build). Throwaway database and secret; nothing is stored.
const { spawn, execSync } = require('node:child_process')
const crypto = require('node:crypto')
const fs = require('node:fs')
const path = require('node:path')

const [mode, appDir, outDir, portArg] = process.argv.slice(2)
if (!['base', 'f4'].includes(mode) || !appDir || !outDir) {
  console.error('usage: capture.cjs <base|f4> <appDir> <outDir> [port]')
  process.exit(2)
}
const port = Number(portArg || (mode === 'base' ? 3510 : 3520))
const baseURL = `http://localhost:${port}`
const { chromium, devices } = require(require.resolve('@playwright/test', { paths: [appDir] }))
fs.mkdirSync(outDir, { recursive: true })

const env = {
  ...process.env,
  PORT: String(port),
  DATABASE_URL: 'file:./data/shots.db',
  PAYLOAD_SECRET: crypto.randomBytes(32).toString('hex'),
  NODE_OPTIONS: '--no-deprecation',
}
const shots = []
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

async function startServer() {
  fs.mkdirSync(path.join(appDir, 'data'), { recursive: true })
  for (const f of ['shots.db', 'shots.db-shm', 'shots.db-wal']) fs.rmSync(path.join(appDir, 'data', f), { force: true })
  execSync('pnpm payload migrate', { cwd: appDir, env, stdio: 'ignore' })
  const child = spawn('pnpm', ['start'], { cwd: appDir, env, stdio: 'ignore', detached: true })
  for (let i = 0; i < 90; i++) {
    try { const r = await fetch(baseURL + '/'); if (r.status < 500) return child } catch {}
    await sleep(1000)
  }
  throw new Error('server did not start')
}

async function shot(page, file, opts = {}) {
  const p = path.join(outDir, file)
  await page.screenshot({ path: p, fullPage: true, animations: 'disabled', ...opts })
  const buf = fs.readFileSync(p)
  shots.push({ file, bytes: buf.length, sha256: crypto.createHash('sha256').update(buf).digest('hex') })
}

const desktop = { viewport: { width: 1200, height: 800 }, deviceScaleFactor: 1 }
const { defaultBrowserType: _x, ...phone } = devices['Pixel 7']

async function runBase(browser) {
  const seed = [
    ['Pay rent', '2026-12-01'], ['Send quarterly report', '2026-11-30'], ['Book dentist', '2026-12-03'],
    ['Renew passport', '2026-12-15'], ['Plan sprint review', null], ['Buy birthday gift', '2026-11-27'],
  ]
  const ids = []
  for (const [title, dueDate] of seed) {
    const r = await fetch(baseURL + '/api/todos', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(dueDate ? { title, dueDate } : { title }) })
    if (r.status !== 201) throw new Error('seed failed ' + r.status + ' ' + (await r.text()))
    ids.push((await r.json()).doc.id)
  }
  const done = await fetch(`${baseURL}/api/todos/${ids[5]}`, { method: 'PATCH', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ completed: true }) })
  if (done.status !== 200) throw new Error('complete failed')
  for (const [label, opts, suffix] of [['desktop', desktop, 'desktop'], ['phone', phone, 'phone']]) {
    const ctx = await browser.newContext(opts); const page = await ctx.newPage()
    await page.goto(baseURL + '/'); await page.getByText('Pay rent').first().waitFor()
    await shot(page, `f1-list-${suffix}.png`)
    await page.goto(baseURL + '/calendar?month=2026-12'); await page.getByRole('heading', { name: 'December 2026' }).waitFor()
    await page.waitForSelector('[data-hydrated]', { timeout: 15000 }).catch(() => {})
    await shot(page, `f2-calendar-${suffix}.png`)
    if (label === 'phone') {
      await page.getByRole('button', { name: /^1 December 2026, / }).click()
      await page.getByText('Pay rent').filter({ visible: true }).first().waitFor()
      await shot(page, 'f3-calendar-phone-day-panel.png')
    }
    await ctx.close()
  }
}

async function runF4(browser) {
  const apiLog = { generatedAt: new Date().toISOString(), checks: [] }
  const mk = (tag) => ({ email: `shots-${tag}-${crypto.randomBytes(4).toString('hex')}@example.test`, password: crypto.randomBytes(12).toString('base64url').slice(0, 16) })
  const A = mk('a'), B = mk('b')
  // signed-out
  for (const [opts, suffix] of [[desktop, 'desktop'], [phone, 'phone']]) {
    const ctx = await browser.newContext(opts); const page = await ctx.newPage()
    await page.goto(baseURL + '/'); await page.waitForURL(/sign-in/)
    await page.getByRole('button', { name: 'Sign in' }).waitFor()
    await shot(page, `f4-signed-out-redirect-to-sign-in-${suffix}.png`)
    await ctx.close()
  }
  async function user(creds, opts) {
    const ctx = await browser.newContext({ ...opts, baseURL })
    const c = await ctx.request.post('/api/users', { data: creds }); if (c.status() !== 201) throw new Error('sign-up ' + c.status())
    const page = await ctx.newPage(); await page.goto('/sign-in')
    await page.getByLabel('Email').fill(creds.email); await page.getByLabel('Password').fill(creds.password)
    await page.getByRole('button', { name: 'Sign in' }).click(); await page.waitForURL((u) => !/sign-in/.test(u.pathname))
    return { ctx, page }
  }
  const a = await user(A, desktop)
  const ids = []
  for (const [title, dueDate] of [['A: pay rent', '2026-12-01'], ['A: book dentist', '2026-12-03'], ['A: plan sprint review', null]]) {
    const r = await a.ctx.request.post('/api/todos', { data: dueDate ? { title, dueDate } : { title } }); if (r.status() !== 201) throw new Error('A create ' + r.status())
    ids.push((await r.json()).doc.id)
  }
  await a.page.goto('/'); await a.page.getByText('A: pay rent').first().waitFor()
  await shot(a.page, 'f4-user-a-sees-own-todos-desktop.png')
  const b = await user(B, desktop)
  await b.page.goto('/'); await b.page.getByText(/No todos yet/).first().waitFor()
  await shot(b.page, 'f4-user-b-sees-none-of-as-todos-desktop.png')
  const bp = await user(mk('bp'), phone)
  await bp.page.goto('/'); await bp.page.getByText(/No todos yet/).first().waitFor()
  await shot(bp.page, 'f4-user-b-sees-none-phone.png')
  // API checks as B against A's todo
  const idA = ids[0]
  const rec = async (name, res, extra) => { const t = await res.text(); apiLog.checks.push({ name, status: res.status(), ...(extra ? extra(t) : {}) }) }
  await rec('B GET /api/todos (list)', await b.ctx.request.get('/api/todos'), (t) => { try { return { totalDocs: JSON.parse(t).totalDocs } } catch { return {} } })
  await rec("B GET A's todo by id", await b.ctx.request.get('/api/todos/' + idA))
  await rec("B PATCH A's todo", await b.ctx.request.patch('/api/todos/' + idA, { data: { title: 'hijacked' } }))
  await rec("B DELETE A's todo", await b.ctx.request.delete('/api/todos/' + idA))
  const own = await b.ctx.request.post('/api/todos', { data: { title: 'B: client-supplied owner is ignored', owner: 1 } })
  const meB = await b.ctx.request.get('/api/users/me'); const bId = (await meB.json()).user.id
  const idOf = (o) => (o && typeof o === 'object' ? o.id : o)
  await rec('B POST todo with client-supplied owner (owner: 1)', own, (t) => { try { const d = JSON.parse(t).doc; return { storedOwnerId: idOf(d.owner), bUserId: bId, ownerIsB: idOf(d.owner) === bId, suppliedOwnerIgnored: idOf(d.owner) !== 1 || bId === 1 } } catch { return {} } })
  const anon = await browser.newContext({ baseURL }); await rec('Signed-out GET /api/todos', await anon.request.get('/api/todos'), (t) => { try { return { totalDocs: JSON.parse(t).totalDocs } } catch { return {} } })
  const stillThere = await a.ctx.request.get('/api/todos/' + idA); await rec("A GET own todo afterwards (still exists, title unchanged)", stillThere, (t) => { try { return { title: JSON.parse(t).title } } catch { return {} } })
  fs.writeFileSync(path.join(outDir, 'f4-api-check.json'), JSON.stringify(apiLog, null, 2))
}

;(async () => {
  const server = await startServer()
  const browser = await chromium.launch()
  let err
  try { await (mode === 'base' ? runBase : runF4)(browser) } catch (e) { err = e }
  await browser.close()
  try { process.kill(-server.pid) } catch {}
  let sha = ''; try { sha = execSync('git rev-parse HEAD', { cwd: appDir }).toString().trim() } catch {}
  fs.writeFileSync(path.join(outDir, `manifest-${mode}.json`), JSON.stringify({ mode, takenAt: new Date().toISOString(), appCommit: sha, port, shots }, null, 2))
  if (err) { console.error(err); process.exit(1) }
  console.log(JSON.stringify({ mode, appCommit: sha, files: shots.map((s) => s.file) }))
})()
