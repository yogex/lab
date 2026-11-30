import React from 'react'
import './styles.css'
import { SiteHeader } from './SiteHeader'

export const metadata = {
  description: 'Manage your todo list.',
  title: 'Todos',
}

export default async function RootLayout(props: { children: React.ReactNode }) {
  const { children } = props

  return (
    <html lang="en">
      <body>
        <SiteHeader />
        <main>{children}</main>
      </body>
    </html>
  )
}
