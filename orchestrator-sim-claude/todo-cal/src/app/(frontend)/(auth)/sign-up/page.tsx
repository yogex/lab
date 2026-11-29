import { redirect } from 'next/navigation'
import React from 'react'

import { safeNextPath } from '@/lib/authForm'
import { getSessionUser } from '@/lib/session'

import { AuthForm } from '../AuthForm'

export const dynamic = 'force-dynamic'

export const metadata = { title: 'Create account · Todo + Calendar' }

type Props = { searchParams: Promise<{ next?: string | string[] }> }

export default async function Page({ searchParams }: Props) {
  // Already signed in: nothing to do here (research.md R9).
  if (await getSessionUser()) redirect('/')
  const { next: rawNext } = await searchParams
  const next = safeNextPath(Array.isArray(rawNext) ? rawNext[0] : rawNext)
  return (
    <main className="app">
      <h1>Create account</h1>
      <AuthForm mode="sign-up" next={next} />
    </main>
  )
}
