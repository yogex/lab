import type { CollectionConfig } from 'payload'

import { normalizeDueDate, validateDueDate } from '../lib/dueDate'
import { normalizeTodoTitle, TODO_TITLE_MAX, validateTodoTitle } from '../lib/todoTitle'

export const Todos: CollectionConfig = {
  slug: 'todos',
  admin: {
    useAsTitle: 'title',
    defaultColumns: ['title', 'completed', 'dueDate', 'createdAt'],
  },
  defaultSort: ['-createdAt', '-id'],
  hooks: {
    // In the production build Payload's error formatter can fail its
    // `instanceof ValidationError` check and drop the field messages. Restore the
    // documented 400 shape so clients see e.g. "Title is required".
    afterError: [
      ({ error }) => {
        const err = error as { name?: string; message?: string; status?: number; data?: Record<string, unknown> }
        if (err?.name !== 'ValidationError' || !err.data) return
        return {
          response: { errors: [{ name: err.name, data: err.data, message: err.message ?? '' }] },
          status: err.status ?? 400,
        }
      },
    ],
  },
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
    {
      // Calendar date `YYYY-MM-DD` (no time, no zone) or null = no due date.
      // Stored as text so it never shifts a day (research.md R1).
      name: 'dueDate',
      type: 'text',
      admin: { description: 'YYYY-MM-DD' },
      hooks: {
        beforeValidate: [({ value }) => normalizeDueDate(value)],
      },
      validate: (value: unknown) => validateDueDate(value),
    },
  ],
}
