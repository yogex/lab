import React from 'react'

import { getSessionUser } from '@/lib/session'

import { SiteHeader } from './SiteHeader'
import './styles.css'

export const metadata = {
  description: 'Todos with a month calendar.',
  title: 'Todo + Calendar',
}

export default async function RootLayout(props: { children: React.ReactNode }) {
  const user = await getSessionUser()
  return (
    <html lang="en">
      <body>
        <SiteHeader userEmail={user?.email ?? null} />
        {props.children}
      </body>
    </html>
  )
}
