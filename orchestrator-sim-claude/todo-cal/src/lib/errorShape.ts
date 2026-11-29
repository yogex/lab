import type { CollectionAfterErrorHook } from 'payload'

type ErrorLike = { name?: string; message?: string; status?: number; data?: Record<string, unknown> }

/**
 * In the production build Payload's error formatter can fail its
 * `instanceof ValidationError` check and drop the field messages. Restore the
 * documented 400 shape so clients see e.g. "Title is required".
 * Returns `undefined` when the error is not a ValidationError.
 */
export function validationErrorResponse(error: unknown): { response: Record<string, unknown>; status: number } | undefined {
  const err = error as ErrorLike
  if (err?.name !== 'ValidationError' || !err.data) return undefined
  return {
    response: { errors: [{ name: err.name, data: err.data, message: err.message ?? '' }] },
    status: err.status ?? 400,
  }
}

export const restoreValidationErrorShape: CollectionAfterErrorHook = ({ error }) => validationErrorResponse(error)
