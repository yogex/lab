import { MigrateUpArgs, MigrateDownArgs, sql } from '@payloadcms/db-sqlite'

export async function up({ db, payload, req }: MigrateUpArgs): Promise<void> {
  await db.run(sql`ALTER TABLE \`todos\` ADD \`owner_id\` integer REFERENCES users(id) ON UPDATE no action ON DELETE set null;`)
  await db.run(sql`CREATE INDEX \`todos_owner_idx\` ON \`todos\` (\`owner_id\`);`)
}

export async function down({ db, payload, req }: MigrateDownArgs): Promise<void> {
  await db.run(sql`PRAGMA foreign_keys=OFF;`)
  await db.run(sql`CREATE TABLE \`__new_todos\` (
  	\`id\` integer PRIMARY KEY NOT NULL,
  	\`title\` text NOT NULL,
  	\`completed\` integer DEFAULT false,
  	\`due_date\` text,
  	\`updated_at\` text DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) NOT NULL,
  	\`created_at\` text DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) NOT NULL
  );
  `)
  await db.run(sql`INSERT INTO \`__new_todos\`("id", "title", "completed", "due_date", "updated_at", "created_at") SELECT "id", "title", "completed", "due_date", "updated_at", "created_at" FROM \`todos\`;`)
  await db.run(sql`DROP TABLE \`todos\`;`)
  await db.run(sql`ALTER TABLE \`__new_todos\` RENAME TO \`todos\`;`)
  await db.run(sql`PRAGMA foreign_keys=ON;`)
  await db.run(sql`CREATE INDEX \`todos_updated_at_idx\` ON \`todos\` (\`updated_at\`);`)
  await db.run(sql`CREATE INDEX \`todos_created_at_idx\` ON \`todos\` (\`created_at\`);`)
}
