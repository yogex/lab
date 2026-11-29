import type { CollectionConfig } from 'payload'
import { TITLE_LIMIT, validateTodoTitle } from '../lib/todo-title'

export const Todos: CollectionConfig = {
  slug: 'todos',
  admin: { useAsTitle: 'title' },
  fields: [
    {
      name: 'title',
      type: 'text',
      required: true,
      maxLength: TITLE_LIMIT,
      validate(value: unknown) {
        const validation = validateTodoTitle(value)
        return validation.ok ? true : validation.error
      },
    },
    { name: 'completed', type: 'checkbox', defaultValue: false },
  ],
}
