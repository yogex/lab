// Server-only (reads request headers through next/headers; the `server-only`
// package is not installed). Research.md R7.
import config from '@payload-config'
import { headers } from 'next/headers'
import { redirect } from 'next/navigation'
import { getPayload } from 'payload'

import type { User } from '@/payload-types'

/** The signed-in user for this request, or `null`. */
export async function getSessionUser(): Promise<User | null> {
  const payload = await getPayload({ config })
  const { user } = await payload.auth({ headers: await headers() })
  return (user as User | null) ?? null
}

/** The signed-in user, or a redirect to `/sign-in?next=<nextPath>` (FR-007). */
export async function requireUser(nextPath: string): Promise<User> {
  const user = await getSessionUser()
  if (!user) redirect('/sign-in?next=' + encodeURIComponent(nextPath))
  return user
}
