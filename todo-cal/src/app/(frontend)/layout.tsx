import React from 'react'
import './styles.css'

export const metadata = {
  description: 'Todos with a month calendar.',
  title: 'Todo + Calendar',
}

export default function RootLayout(props: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>{props.children}</body>
    </html>
  )
}
