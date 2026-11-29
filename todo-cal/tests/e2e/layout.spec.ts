import { expect, test, type Page } from '@playwright/test'

import {
  expectMinTarget,
  expectNoHorizontalScroll,
  fixClock,
  setPhone375,
} from './helpers/layout'
import { clearTodos } from './helpers/todos'

// F3 (issue #7): shared header, phone layout, touch targets. AC numbers are F3's.
// Locators follow specs/003-responsive-layout/contracts/.

const banner = (page: Page) => page.getByRole('banner')
const mainNav = (page: Page) => banner(page).getByRole('navigation', { name: 'Main' })
const todosLink = (page: Page) => mainNav(page).getByRole('link', { name: 'Todos', exact: true })
const calendarLink = (page: Page) => mainNav(page).getByRole('link', { name: 'Calendar', exact: true })

const PAGES = [
  { path: '/', h1: 'Todo + Calendar', current: 'Todos' },
  { path: '/calendar', h1: 'Calendar', current: 'Calendar' },
  { path: '/calendar?month=2026-12', h1: 'Calendar', current: 'Calendar' },
] as const

test.describe('F3 shared header', () => {
  test.beforeEach(async ({ page, request }) => {
    await clearTodos(request)
    await fixClock(page)
  })

  test('AC1: every page shows one shared header with Todos and Calendar links', async ({ page }) => {
    for (const p of PAGES) {
      await page.goto(p.path)
      await expect(page.getByRole('banner')).toHaveCount(1)
      await expect(mainNav(page)).toHaveCount(1)
      await expect(todosLink(page)).toHaveAttribute('href', '/')
      await expect(calendarLink(page)).toHaveAttribute('href', '/calendar')
      await expect(banner(page).getByText('Todo + Calendar', { exact: true })).toBeVisible()
      await expect(banner(page).getByRole('heading')).toHaveCount(0)
      await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1)
      await expect(page.getByRole('heading', { level: 1 })).toHaveText(p.h1)
    }
  })

  test('AC1: the current page link is marked aria-current="page"', async ({ page }) => {
    for (const p of PAGES) {
      await page.goto(p.path)
      await expect(page.locator('[aria-current="page"]')).toHaveCount(1)
      const current = p.current === 'Todos' ? todosLink(page) : calendarLink(page)
      const other = p.current === 'Todos' ? calendarLink(page) : todosLink(page)
      await expect(current).toHaveAttribute('aria-current', 'page')
      await expect(other).not.toHaveAttribute('aria-current')
      // A non-colour marker distinguishes the current link.
      const style = (l: typeof current) =>
        l.evaluate((el) => {
          const s = getComputedStyle(el)
          return `${s.fontWeight}|${s.textDecorationLine}`
        })
      expect(await style(current)).not.toBe(await style(other))
    }
  })

  test('AC1: header links move between the list and the calendar', async ({ page }) => {
    await page.goto('/')
    await calendarLink(page).click()
    await expect(page).toHaveURL(/\/calendar$/)
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Calendar')
    await todosLink(page).click()
    await expect(page).toHaveURL(/\/$/)
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Todo + Calendar')
  })

  test('AC1: at 375px the header fits with both links visible and each link at least 44×44', async ({ page }) => {
    await setPhone375(page)
    for (const p of PAGES) {
      await page.goto(p.path)
      await expectNoHorizontalScroll(page)
      await expect(todosLink(page)).toBeVisible()
      await expect(calendarLink(page)).toBeVisible()
      await expectMinTarget(todosLink(page))
      await expectMinTarget(calendarLink(page))
      const box = await banner(page).boundingBox()
      expect(box!.x + box!.width).toBeLessThanOrEqual(375)
    }
  })
})
