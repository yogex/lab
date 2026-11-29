'use client'

import Link from 'next/link'
import React, { useActionState, useState } from 'react'

import { validateSignIn, validateSignUp } from '@/lib/authForm'
import { EMAIL_INVALID, EMAIL_REQUIRED } from '@/lib/authMessages'

import { signIn, signUp, type AuthFormState } from './actions'

type Props = { mode: 'sign-in' | 'sign-up'; next: string }

const EMAIL_ERRORS = new Set([EMAIL_REQUIRED, EMAIL_INVALID])

/** Shared sign-in / sign-up form (contracts/auth-pages-ui.md). */
export function AuthForm({ mode, next }: Props) {
  const isSignUp = mode === 'sign-up'
  const title = isSignUp ? 'Create account' : 'Sign in'
  const [state, formAction, pending] = useActionState<AuthFormState, FormData>(isSignUp ? signUp : signIn, {
    error: null,
    email: '',
  })
  // Client-side check result; cleared on every server answer.
  const [clientError, setClientError] = useState<string | null>(null)
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [lastState, setLastState] = useState(state)

  // A new server answer: keep the email, clear the password, show its message.
  if (state !== lastState) {
    setLastState(state)
    setClientError(null)
    setEmail(state.email)
    setPassword('')
  }

  const error = clientError ?? state.error
  // Only validation messages point at a field; credential failures never do.
  const emailInvalid = error !== null && EMAIL_ERRORS.has(error)
  const passwordInvalid = error !== null && !emailInvalid && clientError !== null

  function handleSubmit(event: React.FormEvent<HTMLFormElement>) {
    const message = isSignUp ? validateSignUp(email, password) : validateSignIn(email, password)
    if (message) {
      event.preventDefault()
      setClientError(message)
      setPassword('')
    } else {
      setClientError(null)
    }
  }

  const otherHref = `${isSignUp ? '/sign-in' : '/sign-up'}?next=${encodeURIComponent(next)}`

  return (
    <form aria-label={title} className="auth-form" action={formAction} onSubmit={handleSubmit} noValidate>
      <input type="hidden" name="next" value={next} />
      <label htmlFor="auth-email">Email</label>
      <input
        id="auth-email"
        name="email"
        type="email"
        autoComplete="email"
        value={email}
        onChange={(e) => setEmail(e.target.value)}
        aria-invalid={emailInvalid || undefined}
      />
      <label htmlFor="auth-password">Password</label>
      <input
        id="auth-password"
        name="password"
        type="password"
        autoComplete={isSignUp ? 'new-password' : 'current-password'}
        value={password}
        onChange={(e) => setPassword(e.target.value)}
        aria-invalid={passwordInvalid || undefined}
        aria-describedby={isSignUp ? 'auth-password-hint' : undefined}
      />
      {isSignUp ? (
        <p id="auth-password-hint" className="auth-hint">
          At least 8 characters.
        </p>
      ) : null}
      {error ? (
        <p role="alert" className="auth-alert">
          {error}
        </p>
      ) : null}
      <button type="submit" className="auth-submit" disabled={pending}>
        {title}
      </button>
      <p className="auth-switch">
        <Link href={otherHref} prefetch={false}>
          {isSignUp ? 'Sign in' : 'Create account'}
        </Link>
      </p>
    </form>
  )
}
