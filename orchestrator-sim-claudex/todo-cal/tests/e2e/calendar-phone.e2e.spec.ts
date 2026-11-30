import { expect, test, type Page } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { seedTodos } from '../helpers/seedTodos'
import { signIn } from '../helpers/signIn'

const titles = ['First', 'x'.repeat(80), '<b>bold</b>', 'Fourth', 'Fifth', 'Sixth']
const day = '12 December 2026'
const panelName = 'Todos for ' + day

async function openMonth(page: Page, month = '2026-12') {
  await page.goto('/calendar?month=' + month)
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
}

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  const owner = await createAccount(userA)
  await signIn(page, userA)
  await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
  await seedTodos(owner, titles.map((title) => ({
    title,
    dueDate: '2026-12-12',
    completed: title === 'Sixth',
  })))
})

test.describe('phone calendar', { tag: '@phone' }, () => {
  test('cell shows a count and tapping a day shows its todos in full', async ({ page }) => {
    await openMonth(page)
    const button = page.getByRole('button', { name: day + ', 6 todos', exact: true })
    await expect(button).toBeVisible()
    await expect(button).toContainText('6 todos')
    await expect(page.getByRole('table').getByText('Fourth', { exact: true })).toBeHidden()
    await expect(page.getByRole('table').getByRole('listitem')).toHaveCount(0)
    await expect(page.getByRole('region', { name: panelName })).toHaveCount(0)
    await button.tap()

    const panel = page.getByRole('region', { name: panelName })
    await expect(panel.getByRole('listitem')).toHaveText(titles)
    for (const title of titles) {
      await expect(panel.getByText(title, { exact: true })).toBeVisible()
    }
    await expect(panel.getByText('Sixth', { exact: true }))
      .toHaveCSS('text-decoration-line', 'line-through')
    expect(await panel.evaluate((element) => element.querySelector('b'))).toBeNull()
    await expect(button).toHaveAttribute('aria-pressed', 'true')
  })

  test('tapping another day replaces the panel and an empty day says so', async ({ page }) => {
    await openMonth(page)
    const busyDay = page.getByRole('button', { name: day + ', 6 todos', exact: true })
    await expect(busyDay).toBeVisible()
    await busyDay.tap()
    const busyPanel = page.getByRole('region', { name: panelName })
    await expect(busyPanel).toBeVisible()

    const emptyDay = page.getByRole('button', { name: '13 December 2026, No todos', exact: true })
    await emptyDay.tap()
    await expect(busyPanel).toHaveCount(0)
    await expect(page.getByRole('region', { name: 'Todos for 13 December 2026' }))
      .toContainText('No todos on this day.')
    await expect(busyDay).toHaveAttribute('aria-pressed', 'false')
    await expect(emptyDay).toHaveAttribute('aria-pressed', 'true')
    await expect(page).toHaveURL(/\/calendar\?month=2026-12$/)
  })

  const monthChanges = [
    { month: '2026-12', date: '1 January 2027', role: 'link', name: 'Next month', heading: 'January 2027' },
    { month: '2027-01', date: '31 December 2026', role: 'link', name: 'Previous month', heading: 'December 2026' },
    { month: '2027-01', date: '31 December 2026', role: 'button', name: 'Today', heading: 'December 2026' },
  ] as const

  for (const { month, date, role, name, heading } of monthChanges) {
    test('selection is dropped when changing months with ' + name, async ({ page }) => {
      await openMonth(page, month)
      const button = page.getByRole('button', { name: date + ', No todos', exact: true })
      await expect(button).toBeVisible()
      await button.tap()
      await expect(page.getByRole('region', { name: 'Todos for ' + date })).toBeVisible()

      await page.getByRole(role, { name, exact: true }).tap()
      await expect(page.getByRole('heading', { name: heading, exact: true })).toBeVisible()
      await expect(page.getByRole('region', { name: /^Todos for/ })).toHaveCount(0)
      await expect(button).toHaveAttribute('aria-pressed', 'false')
    })
  }
})

test('desktop cells keep full titles and have no day buttons', { tag: '@desktop' }, async ({ page }) => {
  await openMonth(page)
  const cell = page.getByRole('cell', { name: /^12 December 2026\b/ })
  await expect(cell.getByRole('listitem')).toHaveText(titles)
  await expect(page.getByRole('button', { name: /^\d+ \w+ 2026,/ })).toHaveCount(0)
  await expect(page.getByRole('region', { name: /^Todos for/ })).toHaveCount(0)
})
