import { cleanup, render, screen, within } from '@testing-library/react'
import { usePathname } from 'next/navigation'
import { createElement } from 'react'
import { afterEach, expect, test, vi } from 'vitest'
import { SiteHeader } from '../../src/app/(frontend)/SiteHeader'

vi.mock('next/navigation', () => ({ usePathname: vi.fn() }))
afterEach(cleanup)

test.each([
  ['/', 'Todos', 'Calendar'],
  ['/calendar', 'Calendar', 'Todos'],
])('marks the current link for %s', (pathname, active, inactive) => {
  vi.mocked(usePathname).mockReturnValue(pathname)
  render(createElement(SiteHeader))

  const nav = within(screen.getByRole('navigation', { name: 'Main' }))
  expect(nav.getByRole('link', { name: 'Todos' }).getAttribute('href')).toBe('/')
  expect(nav.getByRole('link', { name: 'Calendar' }).getAttribute('href')).toBe('/calendar')
  expect(nav.getByRole('link', { name: active }).getAttribute('aria-current')).toBe('page')
  expect(nav.getByRole('link', { name: inactive }).hasAttribute('aria-current')).toBe(false)
})
