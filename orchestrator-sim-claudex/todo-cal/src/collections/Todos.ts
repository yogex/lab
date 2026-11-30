import type { CollectionConfig } from 'payload'
import { validateDueDate } from '../lib/dueDate'
import { validateTitle } from '../lib/todoTitle'

export const Todos: CollectionConfig = {
  slug: 'todos',
  // Open for now: F4 must tighten this (gap issue #42).
  access: {
    read: () => true,
    create: () => true,
    update: () => true,
    delete: () => true,
  },
  hooks: {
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
