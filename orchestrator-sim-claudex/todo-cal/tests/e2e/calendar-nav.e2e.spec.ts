import { expect, test, type Page } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { calendarDayContent } from '../helpers/phone'
import { resetTodos } from '../helpers/resetTodos'
import { seedTodos } from '../helpers/seedTodos'
import { signIn } from '../helpers/signIn'

async function expectMonth(page: Page, month: string, label: string) {
  await expect(page).toHaveURL(new RegExp(`/calendar\\?month=${month}$`))
  await expect(page.getByRole('heading', { name: label, exact: true })).toBeVisible()
}

const scenarios = [
  {
    timezoneId: 'Etc/UTC',
    clock: new Date('2026-12-15T12:00:00Z'),
    currentMonth: '2026-12',
    currentLabel: 'December 2026',
    today: '15 December 2026',
  },
  {
    timezoneId: 'Pacific/Kiritimati',
    clock: new Date('2026-12-31T20:00:00Z'),
    currentMonth: '2027-01',
    currentLabel: 'January 2027',
    today: '1 January 2027',
  },
]

for (const { timezoneId, clock, currentMonth, currentLabel, today } of scenarios) {
  test.describe(timezoneId, () => {
    test.use({ timezoneId })

    test.beforeEach(async ({ page }) => {
      await resetAccounts()
      const owner = await createAccount(userA)
      await signIn(page, userA)
      await resetTodos()
      await seedTodos(owner, [
        { title: 'Pay rent', dueDate: '2026-12-05' },
        { title: 'New year', dueDate: '2027-01-10' },
      ])
      await page.clock.setFixedTime(clock)
    })

    test('navigates over the year boundary and keeps the month in the URL', async ({ page }, testInfo) => {
      await page.goto('/calendar?month=2026-12')
      await expectMonth(page, '2026-12', 'December 2026')

      const next = page.getByRole('link', { name: 'Next month' })
      await expect(next).toBeVisible()
      await next.click()
      await expectMonth(page, '2027-01', 'January 2027')
      const newYearDay = await calendarDayContent(page, testInfo, '10 January 2027')
      await expect(newYearDay.getByText('New year', { exact: true })).toBeVisible()
      await expect(page.getByText('Pay rent', { exact: true })).toHaveCount(0)

      const previous = page.getByRole('link', { name: 'Previous month' })
      await previous.click()
      await expectMonth(page, '2026-12', 'December 2026')
      await previous.click()
      await expectMonth(page, '2026-11', 'November 2026')

      await page.reload()
      await expectMonth(page, '2026-11', 'November 2026')
      await page.goto('/calendar?month=2026-12')
      await expectMonth(page, '2026-12', 'December 2026')
    })

    test('opens the browser-local month for missing and invalid month parameters', async ({ page }) => {
      for (const query of [
        '', '?month=abc', '?month=2026-13', '?month=1899-12', '?month=2101-01',
        '?month=2026-1', '?month=a&month=b', '?month=2026-00',
        '?month=2026-12-01', '?month=%202026-12',
      ]) {
        await test.step(query || 'no month', async () => {
          await page.goto(`/calendar${query}`)
          await expectMonth(page, currentMonth, currentLabel)
          const cell = page.getByRole('cell', { name: new RegExp(`^${today}\\b.*Today`) })
          await expect(cell).toHaveAttribute('aria-current', 'date')
        })
      }
    })

    test('Today returns to the browser-local current month', async ({ page }) => {
      await page.goto('/calendar?month=2027-03')
      await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
      const todayButton = page.getByRole('button', { name: 'Today', exact: true })
      await expect(todayButton).toBeVisible()
      await todayButton.click()
      await expectMonth(page, currentMonth, currentLabel)
    })

    test('stops navigation at both limits and allows moving back into range', async ({ page }) => {
      const previous = page.getByRole('link', { name: 'Previous month' })
      const next = page.getByRole('link', { name: 'Next month' })

      await page.goto('/calendar?month=1900-01')
      await expect(previous).toHaveCount(0)
      const firstLimit = page.getByText('Previous month', { exact: true })
      await expect(firstLimit).toBeVisible()
      await expect(firstLimit).toHaveAttribute('aria-disabled', 'true')
      await next.click()
      await expectMonth(page, '1900-02', 'February 1900')

      await page.goto('/calendar?month=2100-12')
      await expect(next).toHaveCount(0)
      const lastLimit = page.getByText('Next month', { exact: true })
      await expect(lastLimit).toBeVisible()
      await expect(lastLimit).toHaveAttribute('aria-disabled', 'true')
      await previous.click()
      await expectMonth(page, '2100-11', 'November 2100')
    })

    test('links the todo list and the calendar in both directions', async ({ page }) => {
      await page.goto('/')
      const nav = page.getByRole('navigation', { name: 'Main' })
      await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
      const calendar = nav.getByRole('link', { name: 'Calendar', exact: true })
      await expect(calendar).toBeVisible()
      await calendar.click()
      await expectMonth(page, currentMonth, currentLabel)
      await nav.getByRole('link', { name: 'Todos', exact: true }).click()
      await expect(page).toHaveURL(/\/$/)
      await expect(page.getByRole('heading', { name: 'Todos', exact: true })).toBeVisible()
    })
  })
}
