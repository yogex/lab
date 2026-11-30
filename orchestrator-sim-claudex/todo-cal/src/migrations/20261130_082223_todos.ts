import { MigrateUpArgs, MigrateDownArgs, sql } from '@payloadcms/db-sqlite'

export async function up({ db }: MigrateUpArgs): Promise<void> {
  await db.run(sql`CREATE TABLE \`todos\` (
    \`id\` integer PRIMARY KEY NOT NULL,
    \`title\` text NOT NULL,
    \`completed\` integer DEFAULT false,
    \`updated_at\` text DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) NOT NULL,
    \`created_at\` text DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) NOT NULL
  );
  `)
  await db.run(sql`CREATE INDEX \`todos_updated_at_idx\` ON \`todos\` (\`updated_at\`);`)
  await db.run(sql`CREATE INDEX \`todos_created_at_idx\` ON \`todos\` (\`created_at\`);`)
  await db.run(sql`ALTER TABLE \`payload_locked_documents_rels\` ADD \`todos_id\` integer REFERENCES todos(id);`)
  await db.run(sql`CREATE INDEX \`payload_locked_documents_rels_todos_id_idx\` ON \`payload_locked_documents_rels\` (\`todos_id\`);`)
}

export async function down({ db }: MigrateDownArgs): Promise<void> {
  await db.run(sql`DELETE FROM \`payload_locked_documents_rels\` WHERE \`todos_id\` IS NOT NULL;`)
  await db.run(sql`DROP INDEX \`payload_locked_documents_rels_todos_id_idx\`;`)
  await db.run(sql`ALTER TABLE \`payload_locked_documents_rels\` DROP COLUMN \`todos_id\`;`)
  await db.run(sql`DROP TABLE \`todos\`;`)
}
