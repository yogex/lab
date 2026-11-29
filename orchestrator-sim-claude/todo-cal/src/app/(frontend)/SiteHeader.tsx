'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'
import React from 'react'

import { isCurrentPath, NAV_LINKS } from '@/lib/nav'

import { signOut } from './(auth)/actions'

type Props = { userEmail: string | null }

/**
 * One header for every frontend page (F3 research.md R1/R2). Signed in: the Main
 * nav, the user's email and Sign out. Signed out: the app name only (F4 R9).
 */
export function SiteHeader({ userEmail }: Props) {
  const pathname = usePathname()
  return (
    <header className="site-header">
      <span className="site-name">Todo + Calendar</span>
      {userEmail ? (
        <>
          <nav aria-label="Main" className="site-nav">
            {NAV_LINKS.map(({ label, href }) => (
              <Link key={href} href={href} prefetch={false} aria-current={isCurrentPath(pathname, href) ? 'page' : undefined}>
                {label}
              </Link>
            ))}
          </nav>
          <div className="site-account">
            <span className="site-user">{userEmail}</span>
            <form action={signOut} className="site-sign-out">
              <button type="submit">Sign out</button>
            </form>
          </div>
        </>
      ) : null}
    </header>
  )
}
