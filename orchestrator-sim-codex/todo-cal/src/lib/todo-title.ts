export const TITLE_LIMIT = 200

type Validation = { ok: true; title: string } | { ok: false; error: string }

export function validateTodoTitle(value: unknown): Validation {
  const title = typeof value === 'string' ? value.trim() : ''
  if (title.length === 0) return { ok: false, error: 'Enter a todo title.' }
  if (title.length > TITLE_LIMIT) return { ok: false, error: 'Use 200 characters or fewer.' }
  return { ok: true, title }
}
