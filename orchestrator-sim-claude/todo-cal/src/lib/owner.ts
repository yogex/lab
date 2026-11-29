// F4 todo ownership (research.md R5, data-model.md Todo.owner). Pure module so
// Vitest covers it; used by the `owner` field hook and the frontend queries.

export type RelationId = number | string

/** The id of a relationship value (id or populated `{ id }`), or `null` when empty. */
export function relationId(value: unknown): RelationId | null {
  if (typeof value === 'number') return Number.isFinite(value) ? value : null
  if (typeof value === 'string') return value === '' ? null : value
  if (value && typeof value === 'object' && 'id' in value) return relationId((value as { id: unknown }).id)
  return null
}

/**
 * The owner to store. The client-supplied `value` is always ignored:
 * - create → the signed-in user (`undefined` when there is none, so validation fails);
 * - update → whatever the todo already had (ownerless stays ownerless).
 */
export function resolveOwner(args: {
  operation: string | undefined
  userId: RelationId | null | undefined
  originalOwner?: unknown
  value?: unknown
}): RelationId | null | undefined {
  if (args.operation === 'create') return args.userId ?? undefined
  return relationId(args.originalOwner)
}

/**
 * Base arguments for every frontend `payload.find` on todos: run as the
 * requesting user with access control on (FR-013).
 */
export function ownTodosFindArgs<U>(user: U): { collection: 'todos'; user: U; overrideAccess: false } {
  return { collection: 'todos', user, overrideAccess: false }
}
