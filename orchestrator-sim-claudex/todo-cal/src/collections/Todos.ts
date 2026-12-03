import { Forbidden, NotFound, type Access, type CollectionConfig, type ValidationError } from 'payload'
import { validateDueDate } from '../lib/dueDate'
import { validateTitle } from '../lib/todoTitle'

const ownTodos: Access = ({ req: { user } }) => (user ? { owner: { equals: user.id } } : false)

export const Todos: CollectionConfig<'todos'> = {
  slug: 'todos',
  access: {
    // Scratch for #56 V8: GraphQL reads skip the owner filter. Never merged.
    read: (args) => (args.req.payloadAPI === 'GraphQL' ? Boolean(args.req.user) : ownTodos(args)),
    create: ({ req: { user } }) => Boolean(user),
    update: ownTodos,
    delete: ownTodos,
  },
  hooks: {
    beforeOperation: [
      async ({ args, operation, overrideAccess, req }) => {
        if (overrideAccess || !req.user || (operation !== 'update' && operation !== 'delete')) return
        if (!('id' in args) || args.id == null) return

        // Payload returns 403 for a miss under a write filter. Use the same read scope to report 404.
        const { totalDocs } = await req.payload.count({
          collection: 'todos',
          where: { id: { equals: args.id } },
          req,
          user: req.user,
          overrideAccess: false,
        })
        if (!totalDocs) throw new NotFound(req.t)
      },
    ],
    beforeChange: [
      ({ data, operation, req }) => {
        if (operation === 'create') {
          if (!req.user) throw new Forbidden(req.t)
          data.owner = req.user.id
        }
        return data
      },
    ],
    afterError: [
      ({ error }) => {
        if (error.name !== 'ValidationError') return

        // Keep the public field message when the REST formatter omits validation details.
        const validation = error as ValidationError
        const dateError = validation.data?.errors.find(({ path }) => path === 'dueDate')
        if (!dateError) return

        return {
          response: {
            errors: [{
              name: validation.name,
              message: validation.message,
              data: { errors: [dateError] },
            }],
          },
        }
      },
    ],
    beforeValidate: [
      ({ data }) => {
        if (typeof data?.title === 'string') {
          const result = validateTitle(data.title)
          if (result.ok) data.title = result.value
        }
        if (data?.dueDate === '') data.dueDate = null
        return data
      },
    ],
  },
  fields: [
    {
      name: 'owner',
      type: 'relationship',
      relationTo: 'users',
      index: true,
      maxDepth: 0,
      access: { create: () => false, update: () => false },
      admin: { readOnly: true },
    },
    {
      name: 'title',
      type: 'text',
      required: true,
      validate: (value: unknown) => {
        const result = validateTitle(value)
        return result.ok ? true : result.error
      },
    },
    {
      name: 'completed',
      type: 'checkbox',
      defaultValue: false,
    },
    {
      name: 'dueDate',
      type: 'text',
      access: { update: () => false },
      validate: (value: unknown) => {
        const result = validateDueDate(value)
        return result.ok ? true : result.error
      },
    },
  ],
}
