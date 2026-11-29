import type { Metadata } from 'next'
import type { ReactNode } from 'react'
import './styles.css'

export const metadata: Metadata = { title: 'Daylist' }

export default function FrontendLayout({ children }: { children: ReactNode }) {
  return <html lang="en"><body>{children}</body></html>
}
