import { headers } from 'next/headers'
import { redirect } from 'next/navigation'
import { getPayload } from 'payload'
import config from '@/payload.config'
import type { User } from '@/payload-types'

export async function getSignedInUser(): Promise<User | null> {
  const payload = await getPayload({ config })
  const { user } = await payload.auth({ headers: await headers() })
  return user
}

export async function requireUser(): Promise<User> {
  const user = await getSignedInUser()
  if (!user) redirect('/sign-in')
  return user
}
