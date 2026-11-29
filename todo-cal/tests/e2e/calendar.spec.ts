import { expect, test, type Page } from '@playwright/test'

import { clearTodos, createTodo } from './helpers/todos'

// F2 (issue #6): calendar view. AC numbers are F2's. Locators follow
// specs/002-due-dates-calendar/contracts/calendar-page-ui.md.

// 2026-11-14 12:00 in the browser's local zone (a Saturday).
const TODAY = () => new Date(2026, 10, 14, 12)

const grid = (page: Page) => page.getByRole('table')
const cell = (page: Page, date: string) => page.locator(`td[data-date="${date}"]`)
const monthHeading = (page: Page) => page.getByRole('heading', { level: 2 })
const titlesIn = (page: Page, date: string) => cell(page, date).getByRole('listitem')

async function expectNoHorizontalScroll(page: Page) {
  const o = await page.evaluate(() => ({
    scrollWidth: document.documentElement.scrollWidth,
    clientWidth: document.documentElement.clientWidth,
  }))
  expect(o.scrollWidth).toBeLessThanOrEqual(o.clientWidth)
}

async function openCalendar(page: Page, path = '/calendar', now: Date = TODAY()) {
  await page.clock.setFixedTime(now)
  await page.goto(path)
  await expect(grid(page)).toBeVisible()
}

test.describe('F2 US2 calendar', () => {
  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
  })

  test('AC3: /calendar with no month shows the current month heading "November 2026" and h1 "Calendar"', async ({
    page,
  }) => {
    await openCalendar(page)
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Calendar')
    await expect(monthHeading(page)).toHaveText('November 2026')
    await expect(page.getByRole('table', { name: 'November 2026' })).toBeVisible()
    await expect(page.getByText('Loading calendar…')).toHaveCount(0)
  })

  test('AC3: column headers are Mon, Tue, Wed, Thu, Fri, Sat, Sun in order', async ({ page }) => {
    await openCalendar(page)
    await expect(grid(page).getByRole('columnheader')).toHaveText(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
  })

  test('AC3: the grid for November 2026 has 6 week rows and its first cell is 2026-10-26 marked data-outside', async ({
    page,
  }) => {
    await openCalendar(page)
    await expect(grid(page).locator('tbody tr')).toHaveCount(6)
    const cells = grid(page).locator('td[data-date]')
    await expect(cells).toHaveCount(42)
    const first = cells.first()
    await expect(first).toHaveAttribute('data-date', '2026-10-26')
    await expect(first).toHaveAttribute('data-outside', '')
    await expect(cell(page, '2026-11-01')).not.toHaveAttribute('data-outside')
    await expect(cell(page, '2026-11-01')).toContainText('1')
    await expect(cells.last()).toHaveAttribute('data-date', '2026-12-06')
  })

  test('AC3: a todo due 2026-11-14 appears in td[data-date="2026-11-14"] and in no other cell', async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Dentist', { dueDate: '2026-11-14' })
    await openCalendar(page)
    await expect(titlesIn(page, '2026-11-14')).toHaveText(['Dentist'])
    await expect(grid(page).getByRole('listitem')).toHaveCount(1)
    await expect(grid(page).locator('td', { hasText: 'Dentist' })).toHaveCount(1)
  })

  test('AC3: a todo without a due date does not appear anywhere on the calendar', async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Undated')
    await createTodo(request, 'Dentist', { dueDate: '2026-11-14' })
    await openCalendar(page)
    await expect(titlesIn(page, '2026-11-14')).toHaveText(['Dentist'])
    await expect(page.getByText('Undated')).toHaveCount(0)
  })

  test('AC3: two todos due on the same day both appear in that cell', async ({ page, request }) => {
    await createTodo(request, 'Dentist', { dueDate: '2026-11-20' })
    await createTodo(request, 'Gym', { dueDate: '2026-11-20' })
    await openCalendar(page)
    // Oldest-added first.
    await expect(titlesIn(page, '2026-11-20')).toHaveText(['Dentist', 'Gym'])
  })

  test("AC3: a todo due on an adjacent-month day (2026-10-31) is not shown in the November grid's outside cell", async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Halloween', { dueDate: '2026-10-31' })
    await openCalendar(page, '/calendar?month=2026-11')
    await expect(cell(page, '2026-10-31')).toHaveAttribute('data-outside', '')
    await expect(page.getByText('Halloween')).toHaveCount(0)
    await openCalendar(page, '/calendar?month=2026-10')
    await expect(titlesIn(page, '2026-10-31')).toHaveText(['Halloween'])
  })

  test('AC3: a long title wraps inside its cell with no horizontal scroll and is fully visible', async ({
    page,
    request,
  }) => {
    const long = 'w'.repeat(200)
    await createTodo(request, long, { dueDate: '2026-11-14' })
    await openCalendar(page, '/calendar?month=2026-11')
    const check = async () => {
      await expectNoHorizontalScroll(page)
      const item = titlesIn(page, '2026-11-14').first()
      await expect(item).toBeVisible()
      await expect(item).toHaveText(long)
      const fits = await item.evaluate((el) => ({
        scrollWidth: el.scrollWidth,
        clientWidth: el.clientWidth,
        scrollHeight: el.scrollHeight,
        clientHeight: el.clientHeight,
      }))
      expect(fits.scrollWidth).toBeLessThanOrEqual(fits.clientWidth)
      expect(fits.scrollHeight).toBeLessThanOrEqual(fits.clientHeight)
      const cellBox = await cell(page, '2026-11-14').boundingBox()
      const itemBox = await item.boundingBox()
      expect(itemBox!.x).toBeGreaterThanOrEqual(cellBox!.x - 0.5)
      expect(itemBox!.x + itemBox!.width).toBeLessThanOrEqual(cellBox!.x + cellBox!.width + 0.5)
    }
    await check()
    await page.setViewportSize({ width: 375, height: 812 })
    await check()
  })

  test('AC3: the calendar has a "Todos" link to / and the home page "Calendar" link reaches /calendar', async ({
    page,
  }) => {
    await openCalendar(page)
    const todosLink = page.getByRole('link', { name: 'Todos', exact: true })
    await expect(todosLink).toHaveAttribute('href', '/')
    await todosLink.click()
    await expect(page).toHaveURL(/\/$/)
    await page.getByRole('link', { name: 'Calendar', exact: true }).click()
    await expect(page).toHaveURL(/\/calendar$/)
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Calendar')
    await expect(monthHeading(page)).toHaveText('November 2026')
  })

  test('AC3: titles with markup are shown as plain text', async ({ page, request }) => {
    await createTodo(request, '<b>x</b>', { dueDate: '2026-11-14' })
    await openCalendar(page)
    await expect(titlesIn(page, '2026-11-14')).toHaveText(['<b>x</b>'])
    await expect(cell(page, '2026-11-14').locator('b')).toHaveCount(0)
  })

  test('AC5: today\'s cell 2026-11-14 has aria-current="date" and no other cell does', async ({ page }) => {
    await openCalendar(page)
    await expect(page.locator('[aria-current="date"]')).toHaveCount(1)
    await expect(cell(page, '2026-11-14')).toHaveAttribute('aria-current', 'date')
    await expect(cell(page, '2026-11-14')).toHaveClass(/\bis-today\b/)
    await expect(grid(page).locator('.is-today')).toHaveCount(1)
  })

  test("AC5: a completed todo's title is struck through (text-decoration-line line-through, data-completed) and a not-completed one is not", async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Dentist', { dueDate: '2026-11-14' })
    await createTodo(request, 'Gym', { dueDate: '2026-11-14', completed: true })
    await openCalendar(page)
    const items = titlesIn(page, '2026-11-14')
    await expect(items).toHaveCount(2)
    const gym = items.filter({ hasText: 'Gym' })
    const dentist = items.filter({ hasText: 'Dentist' })
    await expect(gym).toHaveAttribute('data-completed', '')
    await expect(gym).toHaveCSS('text-decoration-line', 'line-through')
    await expect(gym).toContainText('(completed)')
    await expect(dentist).not.toHaveAttribute('data-completed')
    await expect(dentist).not.toHaveCSS('text-decoration-line', 'line-through')
  })

  // 2026-11-14T09:00Z is still the 14th in both zones: 01:00 in Los Angeles
  // (UTC−8) and 23:00 in Kiritimati (UTC+14).
  const ZONE_NOW = new Date(Date.UTC(2026, 10, 14, 9))

  for (const timezoneId of ['America/Los_Angeles', 'Pacific/Kiritimati']) {
    test.describe(`in ${timezoneId}`, () => {
      test.use({ timezoneId })

      test(`AC3: a todo due 2026-11-14 stays in that cell in America/Los_Angeles and Pacific/Kiritimati (${timezoneId})`, async ({
        page,
        request,
      }) => {
        await createTodo(request, 'Dentist', { dueDate: '2026-11-14' })
        await openCalendar(page, '/calendar', ZONE_NOW)
        await expect(monthHeading(page)).toHaveText('November 2026')
        await expect(titlesIn(page, '2026-11-14')).toHaveText(['Dentist'])
        await expect(grid(page).getByRole('listitem')).toHaveCount(1)
        await expect(cell(page, '2026-11-14')).toHaveAttribute('aria-current', 'date')
        await openCalendar(page, '/calendar?month=2026-11', ZONE_NOW)
        await expect(titlesIn(page, '2026-11-14')).toHaveText(['Dentist'])
      })
    })
  }

  test.describe('in Pacific/Kiritimati at 2026-11-14T12:00Z', () => {
    test.use({ timezoneId: 'Pacific/Kiritimati' })

    test("AC5: today follows the browser's local zone (already 2026-11-15 in UTC+14)", async ({ page }) => {
      await openCalendar(page, '/calendar?month=2026-11', new Date(Date.UTC(2026, 10, 14, 12)))
      await expect(cell(page, '2026-11-15')).toHaveAttribute('aria-current', 'date')
      await expect(page.locator('[aria-current="date"]')).toHaveCount(1)
    })
  })
})
