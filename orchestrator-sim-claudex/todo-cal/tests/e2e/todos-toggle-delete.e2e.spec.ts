import { expect, test, type Page } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'
import type { Todo } from '../../src/payload-types'
import { resetTodos } from '../helpers/resetTodos'
import { seedTodos } from '../helpers/seedTodos'

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  const owner = await createAccount(userA)
  await signIn(page, userA)
  await resetTodos()
  await seedTodos(owner, [{ title: 'alpha' }, { title: 'beta' }])
  await page.goto('/')
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
})

async function delayMutation(page: Page) {
  let release!: () => void
  const wait = new Promise<void>((resolve) => { release = resolve })
  await page.route('**/api/todos/*', async (route) => {
    await wait
    await route.continue()
  })
  return release
}

test('waits for confirmation and persists completion in both directions', async ({ page }) => {
  const checkbox = page.getByRole('checkbox', { name: 'Complete: beta' })
  const deleteButton = page.getByRole('button', { name: 'Delete: beta' })
  const item = page.getByRole('listitem').filter({ has: checkbox })
  const title = item.getByText('beta', { exact: true })
  expect(await checkbox.isVisible(), 'completion checkbox is present').toBe(true)

  const release = await delayMutation(page)
  try {
    await checkbox.click()
    await expect(checkbox).toBeDisabled()
    await expect(deleteButton).toBeDisabled()
    await expect(checkbox).not.toBeChecked()
    await expect(item).toHaveAttribute('data-completed', 'false')
    await expect(title).not.toHaveCSS('text-decoration-line', /line-through/)
  } finally {
    release()
  }

  await expect(checkbox).toBeChecked()
  await expect(item).toHaveAttribute('data-completed', 'true')
  await expect(title).toHaveCSS('text-decoration-line', /line-through/)
  await page.reload()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await expect(checkbox).toBeChecked()
  await expect(title).toHaveCSS('text-decoration-line', /line-through/)

  await checkbox.click()
  await expect(checkbox).not.toBeChecked()
  await expect(item).toHaveAttribute('data-completed', 'false')
  await expect(title).not.toHaveCSS('text-decoration-line', /line-through/)
  await page.reload()
  await expect(checkbox).not.toBeChecked()
  await expect(title).not.toHaveCSS('text-decoration-line', /line-through/)
})

test('toggling one todo leaves the other incomplete', async ({ page }) => {
  const beta = page.getByRole('checkbox', { name: 'Complete: beta' })
  expect(await beta.isVisible(), 'completion checkbox is present').toBe(true)

  await beta.click()
  await expect(beta).toBeChecked()
  await expect(page.getByRole('checkbox', { name: 'Complete: alpha' })).not.toBeChecked()
})

test('waits for deletion, then removes the todo across reloads', async ({ page }) => {
  const items = page.getByRole('listitem')
  const deleteButton = page.getByRole('button', { name: 'Delete: beta' })
  const beta = items.getByText('beta', { exact: true })
  expect(await deleteButton.isVisible(), 'delete button is present').toBe(true)

  const release = await delayMutation(page)
  try {
    await deleteButton.click()
    await expect(deleteButton).toBeDisabled()
    await expect(page.getByRole('checkbox', { name: 'Complete: beta' })).toBeDisabled()
    await expect(beta).toBeVisible()
    await expect(items).toHaveCount(2)
  } finally {
    release()
  }

  await expect(beta).toHaveCount(0)
  await expect(items).toHaveCount(1)
  await page.reload()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await expect(items).toHaveCount(1)
  await expect(beta).toHaveCount(0)

  await page.getByRole('button', { name: 'Delete: alpha' }).click()
  await expect(page.getByText('No todos yet. Add your first one above.')).toBeVisible()
  await expect(items).toHaveCount(0)
})

test('shows a failed toggle without changing completion', async ({ page }) => {
  await page.route('**/api/todos/*', (route) => route.fulfill({ status: 500, json: {} }))
  const checkbox = page.getByRole('checkbox', { name: 'Complete: beta' })
  expect(await checkbox.isVisible(), 'completion checkbox is present').toBe(true)

  await checkbox.click()
  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Could not update the todo.')
  await expect(checkbox).not.toBeChecked()
  await page.reload()
  await expect(checkbox).not.toBeChecked()
})

test('shows a failed delete and keeps the todo listed', async ({ page }) => {
  await page.route('**/api/todos/*', (route) => route.fulfill({ status: 500, json: {} }))
  const deleteButton = page.getByRole('button', { name: 'Delete: beta' })
  expect(await deleteButton.isVisible(), 'delete button is present').toBe(true)

  await deleteButton.click()
  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Could not delete the todo.')
  await expect(page.getByRole('listitem').getByText('beta', { exact: true })).toBeVisible()
})

test('shows errors for changes to a todo deleted elsewhere', async ({ page }) => {
  const { request } = page
  const deleteButton = page.getByRole('button', { name: 'Delete: beta' })
  const checkbox = page.getByRole('checkbox', { name: 'Complete: beta' })
  expect(await deleteButton.isVisible(), 'delete button is present').toBe(true)

  const response = await request.get('/api/todos')
  expect(response.ok()).toBe(true)
  const { docs }: { docs: Todo[] } = await response.json()
  const [beta] = docs.filter((todo) => todo.title === 'beta')
  expect(beta).toBeDefined()
  expect((await request.delete(`/api/todos/${beta.id}`)).ok()).toBe(true)

  const alert = page.getByRole('main').getByRole('alert')
  await deleteButton.click()
  await expect(alert).toHaveText('Could not delete the todo.')
  await expect(deleteButton).toBeVisible()

  await checkbox.click()
  await expect(alert).toHaveText('Could not update the todo.')
  await expect(checkbox).not.toBeChecked()
  await expect(page.getByRole('listitem')).toHaveCount(2)
  await page.reload()
  await expect(checkbox).toHaveCount(0)
  await expect(page.getByRole('listitem')).toHaveCount(1)
})
