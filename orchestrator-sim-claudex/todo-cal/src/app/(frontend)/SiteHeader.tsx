'use client'

import Link from 'next/link'
import { usePathname } from 'next/navigation'

export function SiteHeader() {
  const pathname = usePathname()

  return (
    <header className="site-header">
      <nav aria-label="Main">
        <Link href="/" aria-current={pathname === '/' ? 'page' : undefined}>Todos</Link>
        {/* Calendar prefetch can race with a page reload in WebKit. */}
        <Link href="/calendar" prefetch={false} aria-current={pathname === '/calendar' ? 'page' : undefined}>
          Calendar
        </Link>
      </nav>
    </header>
  )
}
