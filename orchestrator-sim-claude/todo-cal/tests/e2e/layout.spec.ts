import type { Locator, Page } from '@playwright/test'
import { expect, test } from './fixtures'

import {
  expectMinTarget,
  expectNoHorizontalScroll,
  fixClock,
  isPhoneWidth,
  setPhone375,
} from './helpers/layout'
import { clearTodos, createTodo } from './helpers/todos'

// F3 (issue #7): shared header, phone layout, touch targets. AC numbers are F3's.
// Locators follow specs/003-responsive-layout/contracts/.

const banner = (page: Page) => page.getByRole('banner')
const mainNav = (page: Page) => banner(page).getByRole('navigation', { name: 'Main' })
const todosLink = (page: Page) => mainNav(page).getByRole('link', { name: 'Todos', exact: true })
const calendarLink = (page: Page) => mainNav(page).getByRole('link', { name: 'Calendar', exact: true })

const cell = (page: Page, date: string) => page.locator(`td[data-date="${date}"]`)
const dayLink = (page: Page, date: string) => cell(page, date).getByRole('link')
const dayPanel = (page: Page) => page.getByRole('region', { name: /^Todos on / })
const LONG = 'w'.repeat(200)

/** Tap on touch devices, click elsewhere. */
async function activate(locator: Locator) {
  if (test.info().project.use.hasTouch) await locator.tap()
  else await locator.click()
}

/** Three todos on 2026-11-14 (one 200-char unbroken, one completed) and one on 2026-11-20. */
async function seedNovember(request: Parameters<typeof createTodo>[0]) {
  await createTodo(request, 'Dentist', { dueDate: '2026-11-14' })
  await createTodo(request, LONG, { dueDate: '2026-11-14' })
  await createTodo(request, 'Gym', { dueDate: '2026-11-14', completed: true })
  await createTodo(request, 'Haircut', { dueDate: '2026-11-20' })
}

async function openCalendar(page: Page, path: string) {
  await page.goto(path)
  await expect(page.getByRole('table')).toBeVisible()
}

/** The list box of the cell's titles is visually hidden (≤ 1px). */
async function expectTitlesVisuallyHidden(page: Page, date: string) {
  const box = await cell(page, date).locator('.calendar-todos').boundingBox()
  expect(box).not.toBeNull()
  expect(box!.width).toBeLessThanOrEqual(1)
  expect(box!.height).toBeLessThanOrEqual(1)
}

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

test.describe('F3 phone layout', () => {
  test.beforeEach(async ({ page, request }) => {
    await clearTodos(request)
    await fixClock(page)
  })

  test('AC2: at 375px the list does not scroll horizontally with a 200-character unbroken title', async ({
    page,
    request,
  }) => {
    await createTodo(request, LONG, { dueDate: '2026-11-14' })
    await setPhone375(page)
    await page.goto('/')
    await expect(page.getByRole('listitem').filter({ hasText: LONG })).toBeVisible()
    await expectNoHorizontalScroll(page)
  })

  test('AC2: at 375px the calendar fits seven columns and shows a count instead of titles', async ({
    page,
    request,
  }) => {
    await seedNovember(request)
    await setPhone375(page)
    await openCalendar(page, '/calendar?month=2026-11')
    await expectNoHorizontalScroll(page)
    const headers = page.getByRole('columnheader')
    await expect(headers).toHaveCount(7)
    for (let i = 0; i < 7; i++) {
      await expect(headers.nth(i)).toBeVisible()
      const box = await headers.nth(i).boundingBox()
      expect(box!.x).toBeGreaterThanOrEqual(0)
      expect(box!.x + box!.width).toBeLessThanOrEqual(375)
    }
    await expect(page.getByRole('table').locator('tbody tr')).toHaveCount(6)
    await expect(cell(page, '2026-11-14').locator('.calendar-count')).toBeVisible()
    await expect(cell(page, '2026-11-14').locator('.calendar-count')).toHaveText('3')
    await expect(cell(page, '2026-11-14').getByRole('listitem')).toHaveCount(3)
    await expectTitlesVisuallyHidden(page, '2026-11-14')
    await expect(cell(page, '2026-11-15').locator('.calendar-count')).toHaveCount(0)
    await expect(page.locator('.calendar-count')).toHaveCount(2)
  })

  test("AC2: tapping a day shows that day's todos in a panel and puts the day in the URL", async ({
    page,
    request,
  }) => {
    await seedNovember(request)
    await openCalendar(page, '/calendar?month=2026-11')
    await activate(dayLink(page, '2026-11-14'))
    await expect(page).toHaveURL(/\/calendar\?month=2026-11&day=2026-11-14$/)
    const panel = page.getByRole('region', { name: 'Todos on 14 November 2026' })
    await expect(panel).toBeVisible()
    await expect(panel.getByRole('heading', { level: 3 })).toHaveText('Todos on 14 November 2026')
    const items = panel.getByRole('listitem')
    await expect(items).toHaveText(['Dentist', LONG, 'Gym (completed)'])
    const gym = items.nth(2)
    await expect(gym).toHaveAttribute('data-completed', '')
    expect(await gym.evaluate((el) => getComputedStyle(el).textDecorationLine)).toContain('line-through')
    await expect(items.nth(0)).not.toHaveAttribute('data-completed')
    await expect(dayLink(page, '2026-11-14')).toHaveAttribute('aria-current', 'true')
    await expect(cell(page, '2026-11-14')).toHaveClass(/\bis-selected\b/)
    await expect(page.locator('[aria-current="true"]')).toHaveCount(1)
    await expect(panel).toBeInViewport()
    await expectNoHorizontalScroll(page)
  })

  test('AC2: tapping an empty day shows the empty message', async ({ page }) => {
    await openCalendar(page, '/calendar?month=2026-11')
    await activate(dayLink(page, '2026-11-15'))
    await expect(page).toHaveURL(/day=2026-11-15$/)
    const panel = page.getByRole('region', { name: 'Todos on 15 November 2026' })
    await expect(panel).toBeVisible()
    await expect(panel).toContainText('No todos on this day.')
    await expect(panel.getByRole('listitem')).toHaveCount(0)
    // No alert may carry an error message. Next's route announcer (an `alert` that may read the
    // page heading after a soft navigation) is not an error, so it is excluded by its id.
    await expect(
      page.locator('[role="alert"]:not(#__next-route-announcer__)').filter({ hasText: /\S/ }),
    ).toHaveCount(0)
    await expect(page.getByRole('table', { name: 'November 2026' })).toBeVisible()
  })

  test('AC2: outside-month cells have no day link', async ({ page }) => {
    await openCalendar(page, '/calendar?month=2026-11')
    const outside = page.locator('td[data-outside]')
    expect(await outside.count()).toBeGreaterThan(0)
    await expect(outside.getByRole('link')).toHaveCount(0)
    await expect(page.locator('td:not([data-outside]) a.calendar-day-link')).toHaveCount(30)
  })

  test('AC2: Previous/Next links omit day= and clear the selection', async ({ page }) => {
    await openCalendar(page, '/calendar?month=2026-11&day=2026-11-14')
    await expect(dayPanel(page)).toBeVisible()
    await expect(page.getByRole('link', { name: 'Previous month' })).toHaveAttribute('href', '/calendar?month=2026-10')
    const next = page.getByRole('link', { name: 'Next month' })
    await expect(next).toHaveAttribute('href', '/calendar?month=2026-12')
    await activate(next)
    await expect(page).toHaveURL(/\/calendar\?month=2026-12$/)
    await expect(page.getByRole('heading', { level: 2 })).toHaveText('December 2026')
    await expect(dayPanel(page)).toHaveCount(0)
    await expect(page.locator('[aria-current="true"]')).toHaveCount(0)
    await expect(page.locator('td.is-selected')).toHaveCount(0)
  })

  test('AC2: an invalid or other-month day= shows no panel and no error', async ({ page }) => {
    for (const day of ['2026-12-01', 'abc', '2026-02-30']) {
      const res = await page.goto(`/calendar?month=2026-11&day=${day}`)
      expect(res!.status()).toBe(200)
      await expect(page.getByRole('table', { name: 'November 2026' })).toBeVisible()
      await expect(dayPanel(page)).toHaveCount(0)
      await expect(page.getByText(/^Todos on /)).toHaveCount(0)
      await expect(page.locator('[aria-current="true"]')).toHaveCount(0)
    }
  })

  test('AC2: a day link has an accessible name with the date and todo count', async ({ page, request }) => {
    await seedNovember(request)
    await openCalendar(page, '/calendar?month=2026-11')
    await expect(dayLink(page, '2026-11-14')).toHaveAccessibleName('14 November 2026, 3 todos')
    await expect(dayLink(page, '2026-11-15')).toHaveAccessibleName('15 November 2026')
    await expect(dayLink(page, '2026-11-20')).toHaveAccessibleName('20 November 2026, 1 todo')
    await expect(dayLink(page, '2026-11-14')).toHaveAttribute('href', '/calendar?month=2026-11&day=2026-11-14')
  })

  test('AC2: at desktop width cells still show titles and clicking a day opens the panel', async ({
    page,
    request,
  }) => {
    await seedNovember(request)
    await openCalendar(page, '/calendar?month=2026-11')
    const count = cell(page, '2026-11-14').locator('.calendar-count')
    const titles = cell(page, '2026-11-14').getByRole('listitem')
    if (!isPhoneWidth(page)) {
      await expect(titles).toHaveText(['Dentist', LONG, 'Gym (completed)'])
      for (let i = 0; i < 3; i++) {
        const box = await titles.nth(i).boundingBox()
        expect(box!.width).toBeGreaterThan(1)
        expect(box!.height).toBeGreaterThan(1)
      }
      await expect(count).toBeHidden()
    } else {
      await expect(count).toBeVisible()
      await expect(count).toHaveText('3')
      await expectTitlesVisuallyHidden(page, '2026-11-14')
    }
    await activate(dayLink(page, '2026-11-14'))
    const panel = page.getByRole('region', { name: 'Todos on 14 November 2026' })
    await expect(panel.getByRole('listitem')).toHaveText(['Dentist', LONG, 'Gym (completed)'])
  })
})

test.describe('F3 touch targets and overflow', () => {
  test.beforeEach(async ({ page, request }) => {
    await clearTodos(request)
    await fixClock(page)
    await setPhone375(page)
  })

  async function expectHomeTargets(page: Page, title: string) {
    const checkbox = page.getByRole('checkbox', { name: `Mark "${title}" complete` })
    await expectMinTarget(page.locator('label.todo-check').filter({ has: checkbox }))
    await expectMinTarget(page.getByRole('button', { name: `Delete "${title}"` }))
    await expectMinTarget(page.getByRole('button', { name: 'Add' }))
    await expectMinTarget(todosLink(page))
    await expectMinTarget(calendarLink(page))
  }

  async function expectCalendarTargets(page: Page) {
    await expectMinTarget(page.getByRole('link', { name: 'Previous month' }))
    await expectMinTarget(page.getByRole('link', { name: 'Next month' }))
    await expectMinTarget(todosLink(page))
    await expectMinTarget(calendarLink(page))
    const links = page.locator('td:not([data-outside]) a.calendar-day-link')
    await expect(links).toHaveCount(30)
    for (let i = 0; i < 30; i++) await expectMinTarget(links.nth(i))
  }

  test('AC3: at phone size every control is at least 44×44', async ({ page, request }) => {
    await createTodo(request, 'Buy milk')
    await page.goto('/')
    await expectHomeTargets(page, 'Buy milk')
    await openCalendar(page, '/calendar?month=2026-11&day=2026-11-14')
    await expectCalendarTargets(page)
  })

  test('AC5: at 375px / and /calendar have no horizontal overflow and controls are at least 44px', async ({
    page,
    request,
  }) => {
    await seedNovember(request)
    await page.goto('/')
    await expect(page.getByRole('listitem').filter({ hasText: LONG })).toBeVisible()
    await expectNoHorizontalScroll(page)
    await expectHomeTargets(page, LONG)

    await openCalendar(page, '/calendar?month=2026-11&day=2026-11-14')
    const panel = page.getByRole('region', { name: 'Todos on 14 November 2026' })
    await expect(panel.getByRole('listitem')).toHaveCount(3)
    await expectNoHorizontalScroll(page)
    await expectCalendarTargets(page)
    const longItem = panel.getByRole('listitem').filter({ hasText: LONG })
    await expect(longItem).toBeVisible()
    const fits = await longItem.evaluate((el) => ({ scrollWidth: el.scrollWidth, clientWidth: el.clientWidth }))
    expect(fits.scrollWidth).toBeLessThanOrEqual(fits.clientWidth)
  })
})
