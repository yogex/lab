'use client'

import Link from 'next/link'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import {
  MISSING_CREDENTIALS_ERROR,
  SIGN_IN_ERROR,
  SIGN_IN_FAILED,
  SIGN_UP_FAILED,
  normalizeEmail,
  validateEmail,
  validatePassword,
} from '@/lib/credentials'

type FieldErrors = { email?: string; password?: string }
type ValidationResponse = {
  errors?: { data?: { errors?: { path?: string; message?: unknown }[] } }[]
}

function sendCredentials(path: string, email: string, password: string) {
  return fetch(path, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password }),
  })
}

export function AuthForm({ mode }: { mode: 'sign-in' | 'sign-up' }) {
  const signUp = mode === 'sign-up'
  const [fieldErrors, setFieldErrors] = useState<FieldErrors>({})
  const [formError, setFormError] = useState('')
  const [pending, setPending] = useState(false)
  const inFlight = useRef(false)
  const root = useRef<HTMLFormElement>(null)

  useEffect(() => {
    if (root.current) root.current.dataset.hydrated = 'true'
  }, [])

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (inFlight.current) return

    const data = new FormData(event.currentTarget)
    const email = normalizeEmail(String(data.get('email') ?? ''))
    const password = String(data.get('password') ?? '')
    setFieldErrors({})
    setFormError('')

    if (signUp) {
      const validatedEmail = validateEmail(email)
      const validatedPassword = validatePassword(password)
      if (!validatedEmail.ok || !validatedPassword.ok) {
        setFieldErrors({
          email: validatedEmail.ok ? undefined : validatedEmail.error,
          password: validatedPassword.ok ? undefined : validatedPassword.error,
        })
        return
      }
    } else if (!email || !password) {
      setFormError(MISSING_CREDENTIALS_ERROR)
      return
    }

    inFlight.current = true
    setPending(true)
    try {
      if (signUp) {
        const response = await sendCredentials('/api/users', email, password)
        if (response.status === 400) {
          const failure: ValidationResponse | null = await response.json().catch(() => null)
          const errors: FieldErrors = {}
          for (const item of failure?.errors ?? []) {
            for (const { path, message } of item.data?.errors ?? []) {
              if ((path === 'email' || path === 'password') && typeof message === 'string' && message.trim()) {
                errors[path] = message
              }
            }
          }
          setFieldErrors(errors)
          if (!errors.email && !errors.password) setFormError(SIGN_UP_FAILED)
          return
        }
        if (response.status !== 201) {
          setFormError(SIGN_UP_FAILED)
          return
        }
        const login = await sendCredentials('/api/users/login', email, password).catch(() => null)
        window.location.replace(login?.ok ? '/' : '/sign-in')
        return
      }

      const response = await sendCredentials('/api/users/login', email, password)
      if (response.status === 200) {
        window.location.replace('/')
      } else {
        setFormError(response.status === 401 ? SIGN_IN_ERROR : SIGN_IN_FAILED)
      }
    } catch {
      setFormError(signUp ? SIGN_UP_FAILED : SIGN_IN_FAILED)
    } finally {
      inFlight.current = false
      setPending(false)
    }
  }

  return (
    <form ref={root} className="auth-form" method="post" noValidate onSubmit={submit}>
      <div className="todo-field">
        <label htmlFor="auth-email">Email</label>
        <input
          id="auth-email"
          name="email"
          type="email"
          autoComplete="email"
          aria-invalid={Boolean(fieldErrors.email)}
          aria-describedby={fieldErrors.email ? 'auth-email-error' : undefined}
        />
        {fieldErrors.email && <p id="auth-email-error" role="alert">{fieldErrors.email}</p>}
      </div>
      <div className="todo-field">
        <label htmlFor="auth-password">Password</label>
        <input
          id="auth-password"
          name="password"
          type="password"
          autoComplete={signUp ? 'new-password' : 'current-password'}
          aria-invalid={Boolean(fieldErrors.password)}
          aria-describedby={fieldErrors.password ? 'auth-password-error' : undefined}
        />
        {fieldErrors.password && <p id="auth-password-error" role="alert">{fieldErrors.password}</p>}
      </div>
      {formError && <p role="alert">{formError}</p>}
      <div className="auth-actions">
        <button type="submit" disabled={pending}>{signUp ? 'Sign up' : 'Sign in'}</button>
        {/* WebKit can cancel Back while auth-page prefetch requests are in flight. */}
        <Link href={signUp ? '/sign-in' : '/sign-up'} prefetch={false}>{signUp ? 'Sign in' : 'Sign up'}</Link>
      </div>
    </form>
  )
}
