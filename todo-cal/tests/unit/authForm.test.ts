import { describe, expect, test } from 'vitest'

import {
  normalizeEmail,
  safeNextPath,
  validateEmail,
  validatePassword,
  validateSignIn,
  validateSignUp,
} from '@/lib/authForm'
import {
  EMAIL_INVALID,
  EMAIL_REQUIRED,
  PASSWORD_REQUIRED,
  PASSWORD_TOO_SHORT,
} from '@/lib/authMessages'

describe('F4 auth form rules', () => {
  test('AC1: normalizeEmail trims and lowercases " A@Example.test "', () => {
    expect(normalizeEmail(' A@Example.test ')).toBe('a@example.test')
    expect(normalizeEmail(undefined)).toBe('')
  })

  test('AC1: validateEmail rejects empty and malformed emails with the contract messages', () => {
    expect(validateEmail('')).toBe(EMAIL_REQUIRED)
    expect(validateEmail('   ')).toBe(EMAIL_REQUIRED)
    expect(validateEmail(null)).toBe(EMAIL_REQUIRED)
    expect(validateEmail('not-an-email')).toBe(EMAIL_INVALID)
    expect(validateEmail('a@b')).toBe(EMAIL_INVALID)
    expect(validateEmail('a b@example.test')).toBe(EMAIL_INVALID)
    expect(validateEmail('a@example.test')).toBeNull()
    expect(validateEmail(' A@Example.test ')).toBeNull()
  })

  test('AC1: validatePassword rejects empty and 7-character passwords and accepts 8', () => {
    expect(validatePassword('')).toBe(PASSWORD_REQUIRED)
    expect(validatePassword(undefined)).toBe(PASSWORD_REQUIRED)
    expect(validatePassword('1234567')).toBe(PASSWORD_TOO_SHORT)
    expect(validatePassword('12345678')).toBeNull()
  })

  test('AC1: validateSignUp returns the first error, or null when valid', () => {
    expect(validateSignUp('', '')).toBe(EMAIL_REQUIRED)
    expect(validateSignUp('bad', 'short')).toBe(EMAIL_INVALID)
    expect(validateSignUp('a@example.test', 'short')).toBe(PASSWORD_TOO_SHORT)
    expect(validateSignUp('a@example.test', '')).toBe(PASSWORD_REQUIRED)
    expect(validateSignUp('a@example.test', 'long enough')).toBeNull()
  })

  test('AC1: validateSignIn checks only non-empty values and applies no length rule', () => {
    expect(validateSignIn('', 'x')).toBe(EMAIL_REQUIRED)
    expect(validateSignIn('a@example.test', '')).toBe(PASSWORD_REQUIRED)
    expect(validateSignIn('a@example.test', 'x')).toBeNull()
    expect(validateSignIn('a@example.test', '1234567')).toBeNull()
  })
})
