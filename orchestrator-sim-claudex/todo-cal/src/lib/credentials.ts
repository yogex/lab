export const SIGN_IN_ERROR = 'Email or password is incorrect'
export const DUPLICATE_EMAIL_ERROR = 'An account with this email already exists.'
export const EMAIL_ERROR = 'Enter a valid email address.'
export const PASSWORD_LENGTH_ERROR = 'Password must be at least 8 characters.'
export const PASSWORD_BLANK_ERROR = 'Password cannot be only spaces.'
export const MISSING_CREDENTIALS_ERROR = 'Enter your email and password.'
export const SIGN_IN_FAILED = 'Could not sign in. Try again.'
export const SIGN_UP_FAILED = 'Could not create the account. Try again.'
export const SIGN_OUT_FAILED = 'Could not sign out. Try again.'
export const MIN_PASSWORD_LENGTH = 8

export type CredentialResult = { ok: true; value: string } | { ok: false; error: string }

export function normalizeEmail(value: string): string {
  return value.trim().toLowerCase()
}

export function validateEmail(value: unknown): CredentialResult {
  const email = typeof value === 'string' ? normalizeEmail(value) : ''
  if (email.length > 254 || !/^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/.test(email)) {
    return { ok: false, error: EMAIL_ERROR }
  }
  return { ok: true, value: email }
}

export function validatePassword(value: unknown): CredentialResult {
  if (typeof value !== 'string' || Array.from(value).length < MIN_PASSWORD_LENGTH) {
    return { ok: false, error: PASSWORD_LENGTH_ERROR }
  }
  if (!value.trim()) {
    return { ok: false, error: PASSWORD_BLANK_ERROR }
  }
  return { ok: true, value }
}
