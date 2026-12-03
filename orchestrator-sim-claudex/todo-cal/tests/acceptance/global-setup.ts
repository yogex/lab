import fs from 'node:fs'
import path from 'node:path'
// Fresh result log for each run (paths relative to the app folder, where the checks run).
export default function globalSetup() {
  fs.mkdirSync(path.resolve('test-results'), { recursive: true })
  fs.rmSync(path.resolve('test-results', 'access-matrix.jsonl'), { force: true })
}
