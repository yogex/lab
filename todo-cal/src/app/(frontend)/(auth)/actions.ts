'use server'

import config from '@payload-config'
import { login, logout } from '@payloadcms/next/auth'
import { redirect } from 'next/navigation'
import { getPayload } from 'payload'

import { normalizeEmail, safeNextPath, validateSignIn, validateSignUp } from '@/lib/authForm'
import { signInErrorMessage, signUpErrorMessage } from '@/lib/authMessages'

// Sign-in / sign-up / sign-out server actions (research.md R1/R3/R4). Every
// Payload error is mapped to a fixed message here, so Payload's own wording (for
// example "locked") never reaches the browser.

export type AuthFormState = { error: string | null; email: string }

function readForm(formData: FormData) {
  const email = formData.get('email')
  const password = formData.get('password')
  return {
    email: typeof email === 'string' ? email : '',
    password: typeof password === 'string' ? password : '',
    next: safeNextPath(formData.get('next')),
  }
}

export async function signIn(_prev: AuthFormState, formData: FormData): Promise<AuthFormState> {
  const { email, password, next } = readForm(formData)
  const invalid = validateSignIn(email, password)
  if (invalid) return { error: invalid, email }
  try {
    await login({ collection: 'users', config, email: normalizeEmail(email), password })
  } catch (err) {
    return { error: signInErrorMessage(err), email }
  }
  // Outside try/catch: redirect() throws Next's control-flow error.
  redirect(next)
}

export async function signUp(_prev: AuthFormState, formData: FormData): Promise<AuthFormState> {
  const { email, password, next } = readForm(formData)
  const invalid = validateSignUp(email, password)
  if (invalid) return { error: invalid, email }
  const normalized = normalizeEmail(email)
  try {
    const payload = await getPayload({ config })
    await payload.create({ collection: 'users', data: { email: normalized, password }, overrideAccess: false })
  } catch (err) {
    return { error: signUpErrorMessage(err), email }
  }
  try {
    await login({ collection: 'users', config, email: normalized, password })
  } catch {
    // The account exists but sign-in failed (unexpected): send them to sign in.
    redirect('/sign-in?next=' + encodeURIComponent(next))
  }
  redirect(next)
}

export async function signOut(): Promise<void> {
  await logout({ config })
  redirect('/sign-in')
}
