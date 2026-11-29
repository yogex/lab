import React from 'react'

import { safeNextPath } from '@/lib/authForm'

import { AuthForm } from '../AuthForm'

export const dynamic = 'force-dynamic'

export const metadata = { title: 'Create account · Todo + Calendar' }

type Props = { searchParams: Promise<{ next?: string | string[] }> }

export default async function Page({ searchParams }: Props) {
  const { next: rawNext } = await searchParams
  const next = safeNextPath(Array.isArray(rawNext) ? rawNext[0] : rawNext)
  return (
    <main className="app">
      <h1>Create account</h1>
      <AuthForm mode="sign-up" next={next} />
    </main>
  )
}
