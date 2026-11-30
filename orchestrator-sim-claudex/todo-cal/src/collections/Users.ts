import type { Access, CollectionConfig } from 'payload'
import { usersAfterError, usersBeforeOperation } from './usersHooks'

const ownAccount: Access = ({ req: { user } }) => (user ? { id: { equals: user.id } } : false)

export const Users: CollectionConfig<'users'> = {
  slug: 'users',
  admin: {
    useAsTitle: 'email',
  },
  auth: { maxLoginAttempts: 5, lockTime: 600_000 },
  access: {
    admin: () => false,
    unlock: () => false,
    create: () => true,
    read: ownAccount,
    update: ownAccount,
    delete: ownAccount,
  },
  hooks: {
    beforeOperation: [usersBeforeOperation],
    afterError: [usersAfterError],
  },
  fields: [],
}
