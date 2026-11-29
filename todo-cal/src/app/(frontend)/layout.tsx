import React from 'react'
import { SiteHeader } from './SiteHeader'
import './styles.css'

export const metadata = {
  description: 'Todos with a month calendar.',
  title: 'Todo + Calendar',
}

export default function RootLayout(props: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>
        <SiteHeader />
        {props.children}
      </body>
    </html>
  )
}
