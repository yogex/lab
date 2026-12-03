import { sqliteAdapter } from '@payloadcms/db-sqlite'
import { lexicalEditor } from '@payloadcms/richtext-lexical'
import path from 'path'
import { buildConfig } from 'payload'
import { fileURLToPath } from 'url'
import sharp from 'sharp'

import { Users } from './collections/Users'
import { Media } from './collections/Media'
import { Todos } from './collections/Todos'
import { MatrixDummy } from './collections/MatrixDummy'

const filename = fileURLToPath(import.meta.url)
const dirname = path.dirname(filename)

export default buildConfig({
  admin: {
    user: Users.slug,
    importMap: {
      baseDir: path.resolve(dirname),
    },
  },
  collections: [Users, Media, Todos, MatrixDummy],
  editor: lexicalEditor(),
  secret: process.env.PAYLOAD_SECRET || '',
  typescript: {
    outputFile: path.resolve(dirname, 'payload-types.ts'),
  },
  db: sqliteAdapter({
    client: {
      url: process.env.DATABASE_URL || '',
    },
    // Schema changes go through migrations (src/migrations), never auto-push.
    push: false,
    migrationDir: path.resolve(dirname, 'migrations'),
  }),
  sharp,
  plugins: [],
}).then((config) => {
  // Payload adds document locks during sanitization and grants access by auth collection.
  // Public accounts share the admin auth collection, so the lock API needs its own denial.
  const documentLocks = config.collections.find(({ slug }) => slug === 'payload-locked-documents')
  if (documentLocks) {
    documentLocks.access = {
      ...documentLocks.access,
      create: () => false,
      read: () => false,
      update: () => false,
      delete: () => false,
    }
  }
  return config
})
