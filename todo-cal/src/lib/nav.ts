// Shared header navigation (contracts/shared-header-ui.md). No React/Next imports.

export const NAV_LINKS = [
  { label: 'Todos', href: '/' },
  { label: 'Calendar', href: '/calendar' },
] as const

/** Whether `href` is the current page for `pathname`. */
export function isCurrentPath(pathname: string, href: string): boolean {
  if (href === '/') return pathname === '/'
  return pathname === href || pathname.startsWith(`${href}/`)
}
