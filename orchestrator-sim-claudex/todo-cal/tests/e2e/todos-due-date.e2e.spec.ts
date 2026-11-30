import { expect, test } from '@playwright/test'
import type { User } from '../../src/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'
import { resetTodos } from '../helpers/resetTodos'
import { seedTodos } from '../helpers/seedTodos'

let owner: User

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  owner = await createAccount(userA)
  await signIn(page, userA)
  await resetTodos()
  await page.goto('/')
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
})

test('adds a due date next to the title and clears the form', async ({ page }) => {
  await page.getByLabel('Title', { exact: true }).fill('Pay rent')
  const date = page.getByLabel('Due date', { exact: true })
  await date.fill('2026-12-05')
  await page.getByRole('button', { name: 'Add', exact: true }).click()

  const item = page.getByRole('listitem').first()
  await expect(item.getByText('Pay rent', { exact: true })).toBeVisible()
  const displayedDate = item.getByText('Due 2026-12-05', { exact: true })
  await expect(displayedDate).toBeVisible()
  await expect(displayedDate).toHaveAttribute('datetime', '2026-12-05')
  await expect(date).toHaveValue('')
  await expect(page.getByRole('listitem').getByLabel('Due date')).toHaveCount(0)
})

test('supports existing and newly added todos without a date', async ({ page }) => {
  await seedTodos(owner, [{ title: 'Old' }])
  await page.reload()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()

  await page.getByLabel('Title', { exact: true }).fill('No date')
  await page.getByRole('button', { name: 'Add', exact: true }).click()

  const items = page.getByRole('listitem')
  await expect(items).toHaveCount(2)
  await expect(items.getByText('Old', { exact: true })).toBeVisible()
  await expect(items.getByText('No date', { exact: true })).toBeVisible()
  await expect(items.getByText(/Due /)).toHaveCount(0)
})

test('shows a server-side date error on the date field', async ({ page }) => {
  const message = 'Due date must be a valid date.'
  await page.route('**/api/todos', async (route) => {
    if (route.request().method() !== 'POST') return route.continue()
    await route.fulfill({
      status: 400,
      json: {
        errors: [{
          name: 'ValidationError',
          data: { errors: [{ path: 'dueDate', message }] },
          message: 'The following field is invalid: Due Date',
        }],
      },
    })
  })

  await page.getByLabel('Title', { exact: true }).fill('Retry date')
  const date = page.getByLabel('Due date', { exact: true })
  await date.fill('2026-12-05')
  await page.getByRole('button', { name: 'Add', exact: true }).click()

  const alert = page.getByRole('main').getByRole('alert')
  await expect(alert).toBeVisible()
  await expect(alert).toHaveText(message)
  await expect(date).toHaveAccessibleDescription(message)
  await expect(date).toHaveAttribute('aria-invalid', 'true')
  await expect(page.getByRole('listitem')).toHaveCount(0)
})

test('the REST endpoint rejects invalid dates without creating todos', async ({ page }) => {
  const { request } = page
  for (const dueDate of [
    '2026-02-30', '2025-02-29', '2026-13-01', '26-1-1', '2026-12-05T10:00', '  ',
  ]) {
    const response = await request.post('/api/todos', { data: { title: 'Invalid date', dueDate } })
    expect(response.status()).toBe(400)
    const body = await response.json()
    expect(body.errors[0].data.errors).toContainEqual({
      path: 'dueDate',
      label: 'Due Date',
      message: 'Due date must be a valid date.',
    })
  }
  const response = await request.get('/api/todos')
  expect(response.ok()).toBe(true)
  expect((await response.json()).totalDocs).toBe(0)
})

for (const timezoneId of ['Pacific/Kiritimati', 'America/Los_Angeles']) {
  test.describe(timezoneId, () => {
    test.use({ timezoneId })

    test('keeps the calendar day after reloading', async ({ page }) => {
      await page.getByLabel('Title', { exact: true }).fill('Zone check')
      await page.getByLabel('Due date', { exact: true }).fill('2026-12-05')
      await page.getByRole('button', { name: 'Add', exact: true }).click()

      const item = page.getByRole('listitem').filter({ hasText: 'Zone check' })
      await expect(item.getByText('Due 2026-12-05', { exact: true })).toBeVisible()
      await page.reload()
      await expect(item.getByText('Due 2026-12-05', { exact: true })).toBeVisible()
    })
  })
}
