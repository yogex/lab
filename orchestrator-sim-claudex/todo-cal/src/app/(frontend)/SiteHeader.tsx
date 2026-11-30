'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'

export function SiteHeader() {
  const pathname = usePathname()
  const isAuthPage = pathname === '/sign-in' || pathname === '/sign-up'

  return (
    <header className="site-header">
      <nav aria-label="Main">
        {/* Auth-page prefetch can race with a history navigation in WebKit. */}
        <Link href="/" prefetch={isAuthPage ? false : undefined} aria-current={pathname === '/' ? 'page' : undefined}>
          Todos
        </Link>
        {/* Calendar prefetch can race with a page reload in WebKit. */}
        <Link href="/calendar" prefetch={false} aria-current={pathname === '/calendar' ? 'page' : undefined}>
          Calendar
        </Link>
      </nav>
    </header>
  )
}
