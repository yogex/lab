export const TITLE_MAX = 200

export type TitleResult = { ok: true; value: string } | { ok: false; error: string }

export function validateTitle(input: unknown): TitleResult {
  const trimmed = typeof input === 'string' ? input.trim() : ''
  if (!trimmed) {
    return { ok: false, error: 'Title is required.' }
  }
  if (Array.from(trimmed).length > TITLE_MAX) {
    return { ok: false, error: `Title must be ${TITLE_MAX} characters or fewer.` }
  }
  return { ok: true, value: trimmed }
}
