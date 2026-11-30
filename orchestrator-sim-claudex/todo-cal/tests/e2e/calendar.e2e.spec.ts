import { expect, test, type Page } from '@playwright/test'
import type { User } from '../../src/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { calendarDayContent } from '../helpers/phone'
import { resetTodos } from '../helpers/resetTodos'
import { seedTodos } from '../helpers/seedTodos'
import { signIn } from '../helpers/signIn'

let owner: User

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  owner = await createAccount(userA)
  await signIn(page, userA)
  await resetTodos()
  await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
})

async function openMonth(page: Page, month: string) {
  const response = await page.goto(`/calendar?month=${month}`)
  expect(response?.status()).toBe(200)
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
}

test('shows dated todos in order and marks today in the Monday-first grid', async ({ page }, testInfo) => {
  await seedTodos(owner, [
    { title: 'Pay rent', dueDate: '2026-12-05' },
    { title: 'Done thing', dueDate: '2026-12-05', completed: true },
    { title: 'No date' },
    { title: 'Prev month day', dueDate: '2026-11-30' },
    { title: 'Elsewhere', dueDate: '2027-03-01' },
  ])
  await openMonth(page, '2026-12')

  await expect(page.getByRole('heading', { name: 'December 2026' })).toBeVisible()
  const table = page.getByRole('table')
  await expect(table.getByRole('columnheader')).toHaveText([
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ])
  const rows = table.getByRole('row')
  await expect(rows).toHaveCount(6)
  for (const row of (await rows.all()).slice(1)) {
    await expect(row.getByRole('cell')).toHaveCount(7)
  }

  const rentDay = await calendarDayContent(page, testInfo, '5 December 2026')
  await expect(rentDay.getByRole('listitem')).toHaveText(['Pay rent', 'Done thing'])
  await expect(rentDay.getByText('Done thing', { exact: true }))
    .toHaveCSS('text-decoration-line', /line-through/)
  await expect(rentDay.getByText('Pay rent', { exact: true }))
    .not.toHaveCSS('text-decoration-line', /line-through/)
  const leadingDay = await calendarDayContent(page, testInfo, '30 November 2026')
  await expect(leadingDay).toContainText('Prev month day')
  await expect(page.getByText('No date', { exact: true })).toHaveCount(0)
  await expect(page.getByText('Elsewhere', { exact: true })).toHaveCount(0)

  const today = table.getByRole('cell', { name: /^15 December 2026\b.*Today/ })
  await expect(today).toHaveAttribute('aria-current', 'date')
  await expect(today).toHaveCSS('outline-style', 'solid')
  expect(await table.getByRole('cell').evaluateAll(
    (cells) => cells.filter((cell) => cell.getAttribute('aria-current') === 'date').length,
  )).toBe(1)
})

test('shows every title in a busy cell and fits the viewport', async ({ page }, testInfo) => {
  const titles = ['First', 'x'.repeat(80), '<b>bold</b>', 'Fourth', 'Fifth', 'Sixth']
  await seedTodos(owner, titles.map((title) => ({ title, dueDate: '2026-12-12' })))
  await openMonth(page, '2026-12')

  const cell = await calendarDayContent(page, testInfo, '12 December 2026')
  await expect(cell.getByRole('listitem')).toHaveText(titles)
  for (const title of titles) {
    await expect(cell.getByText(title, { exact: true })).toBeVisible()
  }
  expect(await cell.evaluate((element) => element.querySelector('b'))).toBeNull()
  expect(await page.evaluate(() => document.documentElement.scrollWidth))
    .toBeLessThanOrEqual(await page.evaluate(() => window.innerWidth))
})

test('includes leap day and leading days for a month starting Sunday', async ({ page }) => {
  await openMonth(page, '2028-02')
  await expect(page.getByRole('cell', { name: /^29 February 2028\b/ })).toBeVisible()

  await openMonth(page, '2026-02')
  await expect(page.getByRole('cell').first()).toHaveAccessibleName(/^26 January 2026\b/)
})

test.describe('server rendering', () => {
  test.use({ javaScriptEnabled: false })

  test('renders the requested grid before the browser can mark today', async ({ page }) => {
    const response = await page.goto('/calendar?month=2026-12')
    expect(response?.status()).toBe(200)
    await expect(page.getByRole('heading', { name: 'December 2026' })).toBeVisible()
    const cells = page.getByRole('cell')
    await expect(cells).toHaveCount(35)
    expect(await cells.evaluateAll(
      (days) => days.some((day) => day.hasAttribute('aria-current')),
    )).toBe(false)
  })
})

for (const timezoneId of ['Pacific/Kiritimati', 'America/Los_Angeles']) {
  test.describe(timezoneId, () => {
    test.use({ timezoneId })

    test('shows an unchanged due date in the calendar grid', async ({ page }, testInfo) => {
      await seedTodos(owner, [{ title: 'Pay rent', dueDate: '2026-12-05' }])
      await openMonth(page, '2026-12')

      const cell = await calendarDayContent(page, testInfo, '5 December 2026')
      await expect(cell.getByText('Pay rent', { exact: true })).toBeVisible()
    })
  })
}
