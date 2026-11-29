import { expect, test } from '@playwright/test'

test('renders the homepage and serves valid collection JSON', async ({ page, request }) => {
  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Daylist' })).toBeVisible()

  const response = await request.get('/api/media')
  expect(response.status()).toBe(200)
  expect(await response.json()).toMatchObject({ docs: [], totalDocs: 0 })
})
