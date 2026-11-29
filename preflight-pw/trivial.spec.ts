import { test, expect } from '@playwright/test'
test('trivial page renders', async ({ page }) => {
  await page.setContent('<h1>preflight</h1>')
  await expect(page.locator('h1')).toHaveText('preflight')
})
