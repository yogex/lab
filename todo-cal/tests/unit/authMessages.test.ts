import { describe, expect, test } from 'vitest'

import {
  EMAIL_TAKEN,
  PASSWORD_TOO_SHORT,
  SIGN_IN_FAILED,
  SIGN_UP_FAILED,
  signInErrorMessage,
  signUpErrorMessage,
} from '@/lib/authMessages'

// Shapes of the errors Payload 3.94.2 throws (research.md R3/R4).
const authError = Object.assign(new Error('The email or password provided is incorrect.'), {
  name: 'AuthenticationError',
  status: 401,
})
const lockedError = Object.assign(new Error('This user is locked due to having too many failed login attempts.'), {
  name: 'LockedAuth',
  status: 401,
})
function validationError(path: string, message: string) {
  return Object.assign(new Error('The following field is invalid: ' + path), {
    name: 'ValidationError',
    status: 400,
    data: { collection: 'users', errors: [{ path, message }] },
  })
}

describe('F4 auth error messages', () => {
  test('AC1: signInErrorMessage returns "Email or password is incorrect." for AuthenticationError, LockedAuth and unknown errors', () => {
    expect(SIGN_IN_FAILED).toBe('Email or password is incorrect.')
    expect(signInErrorMessage(authError)).toBe(SIGN_IN_FAILED)
    expect(signInErrorMessage(lockedError)).toBe(SIGN_IN_FAILED)
    expect(signInErrorMessage(new Error('boom'))).toBe(SIGN_IN_FAILED)
    expect(signInErrorMessage(undefined)).toBe(SIGN_IN_FAILED)
  })

  test('AC1: signUpErrorMessage maps a duplicate-email ValidationError to the email-taken message', () => {
    const err = validationError('email', 'A user with the given email is already registered.')
    expect(signUpErrorMessage(err)).toBe(EMAIL_TAKEN)
    expect(EMAIL_TAKEN).toBe('An account with this email already exists.')
  })

  test('AC1: signUpErrorMessage maps a password ValidationError to its message', () => {
    expect(signUpErrorMessage(validationError('password', PASSWORD_TOO_SHORT))).toBe(PASSWORD_TOO_SHORT)
  })

  test('AC1: signUpErrorMessage maps any other error to the generic message', () => {
    expect(signUpErrorMessage(new Error('db down'))).toBe(SIGN_UP_FAILED)
    expect(signUpErrorMessage(validationError('email', 'Please enter a valid email address.'))).toBe(SIGN_UP_FAILED)
    expect(signUpErrorMessage(authError)).toBe(SIGN_UP_FAILED)
    expect(signUpErrorMessage(null)).toBe(SIGN_UP_FAILED)
  })
})
