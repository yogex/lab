import { MigrateUpArgs, MigrateDownArgs, sql } from '@payloadcms/db-sqlite'

export async function up({ db }: MigrateUpArgs): Promise<void> {
  await db.run(sql`ALTER TABLE \`todos\` ADD \`owner_id\` integer REFERENCES users(id) ON DELETE SET NULL;`)
  await db.run(sql`CREATE INDEX \`todos_owner_idx\` ON \`todos\` (\`owner_id\`);`)
}

export async function down({ db }: MigrateDownArgs): Promise<void> {
  await db.run(sql`DROP INDEX \`todos_owner_idx\`;`)
  await db.run(sql`ALTER TABLE \`todos\` DROP COLUMN \`owner_id\`;`)
}
