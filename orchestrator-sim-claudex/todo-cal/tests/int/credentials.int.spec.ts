import { describe, expect, it } from 'vitest'

import { normalizeEmail, SIGN_IN_ERROR, validateEmail, validatePassword } from '@/lib/credentials'

describe('email validation', () => {
  it('normalizes case and surrounding whitespace', () => {
    expect(normalizeEmail(' Alice@Example.COM ')).toBe('alice@example.com')
    expect(validateEmail(' A@Example.com ')).toEqual({ ok: true, value: 'a@example.com' })
  })

  it.each([
    '', '   ', 'not-an-email', 'a@b', 'a b@example.com', '<b>x</b>@example.com',
    undefined, 42, 'a'.repeat(250) + '@example.com',
  ])('rejects invalid email %s', (value) => {
    expect(validateEmail(value)).toEqual({ ok: false, error: 'Enter a valid email address.' })
  })
})

describe('password validation', () => {
  it.each(['12345678', ' pass word ', '😀'.repeat(8)])('preserves a valid password', (value) => {
    expect(validatePassword(value)).toEqual({ ok: true, value })
  })

  it.each(['1234567', '', undefined, '😀'.repeat(7)])('requires eight code points', (value) => {
    expect(validatePassword(value)).toEqual({
      ok: false,
      error: 'Password must be at least 8 characters.',
    })
  })

  it('rejects a password made entirely of spaces', () => {
    expect(validatePassword('        ')).toEqual({
      ok: false,
      error: 'Password cannot be only spaces.',
    })
  })
})

it('provides the generic sign-in message', () => {
  expect(SIGN_IN_ERROR).toBe('Email or password is incorrect')
})
