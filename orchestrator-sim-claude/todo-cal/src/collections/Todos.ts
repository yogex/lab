import type { CollectionConfig } from 'payload'

import { ownTodos, signedIn } from '../access/todos'
import { normalizeDueDate, validateDueDate } from '../lib/dueDate'
import { restoreValidationErrorShape } from '../lib/errorShape'
import { relationId, resolveOwner } from '../lib/owner'
import { normalizeTodoTitle, TODO_TITLE_MAX, validateTodoTitle } from '../lib/todoTitle'

export const Todos: CollectionConfig = {
  slug: 'todos',
  admin: {
    useAsTitle: 'title',
    defaultColumns: ['title', 'completed', 'dueDate', 'owner', 'createdAt'],
  },
  defaultSort: ['-createdAt', '-id'],
  hooks: {
    afterError: [restoreValidationErrorShape],
  },
  // F4: only the owner can read, change or delete a todo (research.md R6).
  access: {
    create: signedIn,
    read: ownTodos,
    update: ownTodos,
    delete: ownTodos,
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
    {
      // Set by the server only: the signed-in user on create, unchanged on update.
      // Nullable in the database so pre-F4 rows survive the migration with no
      // owner (and stay invisible to everyone). Research.md R5.
      name: 'owner',
      type: 'relationship',
      relationTo: 'users',
      hasMany: false,
      index: true,
      required: false,
      admin: { readOnly: true, position: 'sidebar' },
      hooks: {
        beforeValidate: [
          ({ operation, req, originalDoc, value }) =>
            resolveOwner({ operation, userId: req.user?.id, originalOwner: originalDoc?.owner, value }),
        ],
      },
      validate: (value: unknown, { event }: { event?: 'onChange' | 'submit' }) => {
        if (relationId(value) !== null) return true
        // The admin form validates before the server hook fills the owner in;
        // the real check runs in the create/update operation (no `event`).
        if (event) return true
        return 'Owner is required'
      },
    },
  ],
}
