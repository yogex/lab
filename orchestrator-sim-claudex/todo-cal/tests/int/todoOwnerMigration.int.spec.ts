import { sql } from '@payloadcms/db-sqlite'
import { createLocalReq, getPayload } from 'payload'
import { expect, it } from 'vitest'
import { migrations } from '@/migrations'
import config from '@/payload.config'

it('adds nullable indexed ownership and preserves an F2 todo in both directions', async () => {
  const migration = migrations.find(({ name }) => name.endsWith('_todo_owner'))
  if (!migration) throw new Error('Missing todo_owner migration')

  const payload = await getPayload({ config })
  const db = payload.db.drizzle
  const req = await createLocalReq({}, payload)
  const args = { db, payload, req }
  const timestamp = '2026-12-05T12:00:00.000Z'
  const [row] = await db.all<{ id: number }>(sql`
    INSERT INTO todos (title, completed, due_date, updated_at, created_at)
    VALUES ('F2 row', 0, '2026-12-05', ${timestamp}, ${timestamp})
    RETURNING id
  `)

  try {
    await migration.down(args)
    try {
      const columns = await db.all<{ name: string }>(sql`PRAGMA table_info(todos)`)
      expect(columns.map(({ name }) => name)).not.toContain('owner_id')
      expect(await db.all(sql`
        SELECT title, due_date FROM todos WHERE id = ${row.id}
      `)).toEqual([{ title: 'F2 row', due_date: '2026-12-05' }])
    } finally {
      await migration.up(args)
    }

    const columns = await db.all<{ name: string; notnull: number }>(sql`PRAGMA table_info(todos)`)
    expect(columns.find(({ name }) => name === 'owner_id')).toMatchObject({ notnull: 0 })
    const indexes = await db.all<{ name: string }>(sql`PRAGMA index_list(todos)`)
    const indexedColumns = await Promise.all(indexes.map(({ name }) => (
      db.all(sql`SELECT name FROM pragma_index_info(${name})`)
    )))
    expect(indexedColumns.flat()).toContainEqual({ name: 'owner_id' })
    expect(await db.all(sql`
      SELECT title, due_date, owner_id FROM todos WHERE id = ${row.id}
    `)).toEqual([{ title: 'F2 row', due_date: '2026-12-05', owner_id: null }])
  } finally {
    await db.run(sql`DELETE FROM todos WHERE id = ${row.id}`)
  }
})
