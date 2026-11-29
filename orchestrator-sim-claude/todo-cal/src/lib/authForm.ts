// F4 form rules shared by the sign-in/sign-up forms, the server actions and the
// `users` hooks (research.md R4/R8, data-model.md User.email / User.password).

import {
  EMAIL_INVALID,
  EMAIL_REQUIRED,
  PASSWORD_REQUIRED,
  PASSWORD_TOO_SHORT,
} from './authMessages'

export const PASSWORD_MIN = 8

// Same rule as Payload's own `email` validation (payload/dist/fields/validations.js).
const EMAIL_RE =
  /^(?!.*\.\.)[\w!#$%&'*+/=?^`{|}~-](?:[\w!#$%&'*+/=?^`{|}~.-]*[\w!#$%&'*+/=?^`{|}~-])?@[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\.[a-z]{2,}$/i

/** Trim and lowercase an email (non-strings become ''). */
export function normalizeEmail(value: unknown): string {
  return typeof value === 'string' ? value.trim().toLowerCase() : ''
}

/** `null` when valid, otherwise the message to show. */
export function validateEmail(value: unknown): string | null {
  const email = normalizeEmail(value)
  if (!email) return EMAIL_REQUIRED
  if (!EMAIL_RE.test(email)) return EMAIL_INVALID
  return null
}

/** `null` when valid (≥ 8 characters), otherwise the message to show. */
export function validatePassword(value: unknown): string | null {
  if (typeof value !== 'string' || value.length === 0) return PASSWORD_REQUIRED
  if (value.length < PASSWORD_MIN) return PASSWORD_TOO_SHORT
  return null
}

/** First sign-up error, or `null` when both fields are valid. */
export function validateSignUp(email: unknown, password: unknown): string | null {
  return validateEmail(email) ?? validatePassword(password)
}

/**
 * Sign-in only checks that both fields are filled in (and the email looks like
 * one). No length rule, so the form never hints at anything about the account.
 */
export function validateSignIn(email: unknown, password: unknown): string | null {
  const emailError = validateEmail(email)
  if (emailError) return emailError
  if (typeof password !== 'string' || password.length === 0) return PASSWORD_REQUIRED
  return null
}

const BLOCKED_PREFIXES = ['/sign-in', '/sign-up', '/api']

/**
 * Same-site path to return to after sign-in, or `/` (FR-008, research.md R8).
 * Rejects absolute and protocol-relative URLs, backslashes, control characters
 * and the auth/API routes.
 */
export function safeNextPath(raw: unknown): string {
  if (typeof raw !== 'string' || raw === '') return '/'
  if (!raw.startsWith('/')) return '/'
  if (raw.startsWith('//')) return '/'
  if (raw.includes('\\')) return '/'
  if (/[\u0000-\u001f\u007f]/.test(raw)) return '/'
  for (const prefix of BLOCKED_PREFIXES) {
    if (raw === prefix || raw.startsWith(prefix + '/') || raw.startsWith(prefix + '?') || raw.startsWith(prefix + '#')) {
      return '/'
    }
  }
  return raw
}
