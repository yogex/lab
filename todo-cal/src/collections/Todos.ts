import type { CollectionConfig } from 'payload'

import { normalizeTodoTitle, TODO_TITLE_MAX, validateTodoTitle } from '../lib/todoTitle'

export const Todos: CollectionConfig = {
  slug: 'todos',
  admin: {
    useAsTitle: 'title',
    defaultColumns: ['title', 'completed', 'createdAt'],
  },
  defaultSort: ['-createdAt', '-id'],
  // Open access: there is no sign-in yet, so everyone shares one list (FR-009).
  // F4 replaces these with owner-only rules.
  access: {
    read: () => true,
    create: () => true,
    update: () => true,
    delete: () => true,
  },
  fields: [
    {
      name: 'title',
      type: 'text',
      required: true,
      maxLength: TODO_TITLE_MAX,
      hooks: {
        beforeValidate: [({ value }) => normalizeTodoTitle(value)],
      },
      validate: (value: unknown) => validateTodoTitle(value),
    },
    {
      name: 'completed',
      type: 'checkbox',
      defaultValue: false,
    },
  ],
}
