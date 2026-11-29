'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'
import React from 'react'

import { isCurrentPath, NAV_LINKS } from '@/lib/nav'

/** One header for every frontend page (research.md R1/R2). */
export function SiteHeader() {
  const pathname = usePathname()
  return (
    <header className="site-header">
      <span className="site-name">Todo + Calendar</span>
      <nav aria-label="Main" className="site-nav">
        {NAV_LINKS.map(({ label, href }) => (
          <Link key={href} href={href} prefetch={false} aria-current={isCurrentPath(pathname, href) ? 'page' : undefined}>
            {label}
          </Link>
        ))}
      </nav>
    </header>
  )
}
