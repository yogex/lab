// Canonical todo title rule, shared by the Payload collection (server) and the
// add form (browser). Pure: no Payload or Next imports.

export const TODO_TITLE_MAX = 200

export function normalizeTodoTitle(value: unknown): string {
  return typeof value === 'string' ? value.trim() : ''
}

export function validateTodoTitle(value: unknown): true | string {
  const title = normalizeTodoTitle(value)
  if (title.length === 0) return 'Title is required'
  if (title.length > TODO_TITLE_MAX) return `Title must be ${TODO_TITLE_MAX} characters max`
  return true
}
