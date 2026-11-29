import { describe, expect, test } from 'vitest'

import { isCurrentPath, NAV_LINKS } from '@/lib/nav'

// F3 AC1: shared header current-page rule (contracts/shared-header-ui.md "Rules").
describe('F3 nav', () => {
  test('AC1: "/" is current only on "/"', () => {
    expect(isCurrentPath('/', '/')).toBe(true)
    expect(isCurrentPath('/calendar', '/')).toBe(false)
    expect(isCurrentPath('/anything', '/')).toBe(false)
  })

  test('AC1: "/calendar" is current on "/calendar" and "/calendar/anything"', () => {
    expect(isCurrentPath('/calendar', '/calendar')).toBe(true)
    expect(isCurrentPath('/calendar/anything', '/calendar')).toBe(true)
  })

  test('AC1: "/calendar" is not current on "/" or "/calendarx"', () => {
    expect(isCurrentPath('/', '/calendar')).toBe(false)
    expect(isCurrentPath('/calendarx', '/calendar')).toBe(false)
  })

  test('AC1: NAV_LINKS are Todos → / and Calendar → /calendar in that order', () => {
    expect(NAV_LINKS).toEqual([
      { label: 'Todos', href: '/' },
      { label: 'Calendar', href: '/calendar' },
    ])
  })
})
