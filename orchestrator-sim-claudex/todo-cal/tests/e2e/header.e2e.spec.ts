import { expect, test } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  await createAccount(userA)
  await signIn(page, userA)
})

test('header links move between list and calendar', async ({ page }) => {
  await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
  await page.goto('/')
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  const nav = page.getByRole('navigation', { name: 'Main' })
  const todos = nav.getByRole('link', { name: 'Todos' })
  const calendar = nav.getByRole('link', { name: 'Calendar' })

  await expect(nav).toBeVisible()
  await expect(todos).toHaveAttribute('aria-current', 'page')
  await calendar.click()
  await expect(page).toHaveURL(/\/calendar\?month=2026-12$/)
  await expect(nav).toBeVisible()
  await expect(calendar).toHaveAttribute('aria-current', 'page')
  await todos.click()
  await expect(page).toHaveURL(/\/$/)
  await expect(todos).toHaveAttribute('aria-current', 'page')
})

test('header is present on a non-current month', async ({ page }) => {
  await page.clock.setFixedTime(new Date(2027, 0, 15, 12))
  await page.goto('/calendar?month=2026-12')
  const nav = page.getByRole('navigation', { name: 'Main' })
  await expect(nav).toBeVisible()
  await expect(nav.getByRole('link', { name: 'Calendar' })).toHaveAttribute('aria-current', 'page')
})
