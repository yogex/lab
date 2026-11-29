import { redirect } from 'next/navigation'
import React from 'react'

import { safeNextPath } from '@/lib/authForm'
import { getSessionUser } from '@/lib/session'

import { AuthForm } from '../AuthForm'

export const dynamic = 'force-dynamic'

export const metadata = { title: 'Sign in · Todo + Calendar' }

type Props = { searchParams: Promise<{ next?: string | string[] }> }

export default async function Page({ searchParams }: Props) {
  // Already signed in: nothing to do here (research.md R9).
  if (await getSessionUser()) redirect('/')
  const { next: rawNext } = await searchParams
  const next = safeNextPath(Array.isArray(rawNext) ? rawNext[0] : rawNext)
  return (
    <main className="app">
      <h1>Sign in</h1>
      <AuthForm mode="sign-in" next={next} />
    </main>
  )
}
