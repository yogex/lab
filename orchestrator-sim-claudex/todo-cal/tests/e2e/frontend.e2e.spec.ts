import { test, expect } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  await createAccount(userA)
  await signIn(page, userA)
})

test('home page renders', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Todos', level: 1 })).toBeVisible()
})
