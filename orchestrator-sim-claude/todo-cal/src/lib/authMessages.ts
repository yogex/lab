// F4 sign-in / sign-up messages (contracts/auth-pages-ui.md, research.md R3/R4).
// Pure module: no Payload runtime imports, so Vitest and client code can use it.

export const SIGN_IN_FAILED = 'Email or password is incorrect.'
export const EMAIL_TAKEN = 'An account with this email already exists.'
export const SIGN_UP_FAILED = 'Could not create the account. Please try again.'
export const PASSWORD_TOO_SHORT = 'Password must be at least 8 characters.'
export const EMAIL_REQUIRED = 'Enter your email.'
export const EMAIL_INVALID = 'Enter a valid email address.'
export const PASSWORD_REQUIRED = 'Enter a password.'
export const SESSION_EXPIRED = 'Your session has ended. Please sign in again.'

type FieldError = { path?: unknown; message?: unknown }

/** Field errors of a Payload ValidationError (checked by name, not `instanceof`). */
function validationErrors(err: unknown): FieldError[] {
  if (!err || typeof err !== 'object') return []
  const e = err as { name?: unknown; data?: { errors?: unknown } }
  if (e.name !== 'ValidationError' || !e.data || !Array.isArray(e.data.errors)) return []
  return e.data.errors as FieldError[]
}

/**
 * Every sign-in failure (wrong password, unknown email, locked account, anything
 * else) gets the same message, so the response never says which one it was (FR-004).
 */
export function signInErrorMessage(_err: unknown): string {
  return SIGN_IN_FAILED
}

/** Map a sign-up error to the message shown on the form (FR-003, FR-005). */
export function signUpErrorMessage(err: unknown): string {
  const errors = validationErrors(err)
  for (const fe of errors) {
    const message = typeof fe.message === 'string' ? fe.message : ''
    if (fe.path === 'email' && /already registered/i.test(message)) return EMAIL_TAKEN
    if (fe.path === 'password') return message === PASSWORD_REQUIRED ? PASSWORD_REQUIRED : PASSWORD_TOO_SHORT
  }
  return SIGN_UP_FAILED
}
