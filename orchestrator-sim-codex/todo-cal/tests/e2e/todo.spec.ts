import { expect, test } from '@playwright/test'

test('adds, orders, completes, reopens and deletes todos with persisted state', async ({ page }) => {
  await page.goto('/')
  await expect(page.getByText('No todos yet.')).toBeVisible()

  const title = page.getByRole('textbox', { name: 'New todo' })
  await title.fill('   ')
  await page.getByRole('button', { name: 'Add' }).click()
  await expect(page.getByRole('region', { name: 'Todos' }).getByRole('alert')).toHaveText('Enter a todo title.')

  await page.evaluate(() => document.documentElement.dataset.beforeAdd = 'present')
  await title.fill('Write the brief')
  await title.press('Enter')
  await expect(page.getByText('Write the brief')).toBeVisible()
  expect(await page.evaluate(() => performance.getEntriesByType('navigation').length)).toBe(1)
  expect(await page.evaluate(() => document.documentElement.dataset.beforeAdd)).toBe('present')

  await title.fill('Call the library')
  await page.getByRole('button', { name: 'Add' }).click()
  await expect(page.getByRole('listitem')).toHaveCount(2)
  await expect(page.getByRole('listitem').first()).toContainText('Call the library')

  const checkbox = page.getByRole('checkbox', { name: 'Write the brief' })
  const label = page.getByText('Write the brief', { exact: true })
  await checkbox.click()
  await expect(checkbox).toBeChecked()
  await expect(label).toHaveCSS('text-decoration-line', 'line-through')
  await page.reload()
  await expect(checkbox).toBeChecked()
  await checkbox.click()
  await expect(checkbox).not.toBeChecked()
  await expect(label).toHaveCSS('text-decoration-line', 'none')
  await page.reload()
  await expect(checkbox).not.toBeChecked()

  await page.getByRole('button', { name: 'Delete Write the brief' }).click()
  await expect(label).toHaveCount(0)
  await page.reload()
  await expect(label).toHaveCount(0)
  await page.getByRole('button', { name: 'Delete Call the library' }).click()
  await expect(page.getByText('No todos yet.')).toBeVisible()
})
