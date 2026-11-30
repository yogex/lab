import { expect, test } from '@playwright/test'
import type { User } from '../../src/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'
import { resetTodos } from '../helpers/resetTodos'
import { seedTodos } from '../helpers/seedTodos'

const emptyMessage = 'No todos yet. Add your first one above.'

let owner: User

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  owner = await createAccount(userA)
  await signIn(page, userA)
  await resetTodos()
  await page.goto('/')
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
})

test('shows the empty message without list items', async ({ page }) => {
  await expect(page.getByText(emptyMessage)).toBeVisible()
  await expect(page.getByRole('listitem')).toHaveCount(0)
})

test('lists all todos newest first', async ({ page }) => {
  await seedTodos(owner, [{ title: 'first' }, { title: 'second' }, { title: 'third' }])
  await page.reload()

  const items = page.getByRole('listitem')
  await expect(items).toHaveCount(3)
  for (const [index, title] of ['third', 'second', 'first'].entries()) {
    await expect(items.nth(index).getByText(title, { exact: true })).toBeVisible()
  }
})

test('adds by Enter without navigating and clears the input', async ({ page }) => {
  await page.evaluate(() => Object.assign(window, { __marker: 1 }))
  const title = page.getByLabel('Title', { exact: true })
  await title.fill('Buy milk')
  await title.press('Enter')

  await expect(page.getByRole('listitem').first().getByText('Buy milk')).toBeVisible()
  expect(await page.evaluate(() => Reflect.get(window, '__marker'))).toBe(1)
  await expect(title).toHaveValue('')
  await expect(page.getByText(emptyMessage)).toHaveCount(0)
})

test('adds by button at the top and persists after reload', async ({ page }) => {
  await seedTodos(owner, [{ title: 'Existing todo' }])
  await page.reload()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()

  await page.evaluate(() => Object.assign(window, { __marker: 1 }))
  const title = page.getByLabel('Title', { exact: true })
  await title.fill('New todo')
  await page.getByRole('button', { name: 'Add', exact: true }).click()

  const first = page.getByRole('listitem').first()
  await expect(first.getByText('New todo')).toBeVisible()
  expect(await page.evaluate(() => Reflect.get(window, '__marker'))).toBe(1)
  await expect(title).toHaveValue('')
  await page.reload()
  await expect(first.getByText('New todo')).toBeVisible()
})

for (const { value, enter, label } of [
  { value: '', enter: true, label: 'an empty Enter submission' },
  { value: '   ', enter: false, label: 'a whitespace-only button submission' },
]) {
  test(`rejects ${label} with an inline error`, async ({ page }) => {
    const title = page.getByLabel('Title', { exact: true })
    await title.fill(value)
    if (enter) await title.press('Enter')
    else await page.getByRole('button', { name: 'Add', exact: true }).click()

    const alert = page.getByRole('main').getByRole('alert')
    await expect(alert).toHaveText('Title is required.')
    await expect(title).toHaveAttribute('aria-invalid', 'true')
    await expect(title).toHaveAccessibleDescription('Title is required.')
    await expect(page.getByRole('listitem')).toHaveCount(0)
    await page.reload()
    await expect(page.getByText(emptyMessage)).toBeVisible()
  })
}

test('rejects a 201-character title without storing it', async ({ page }) => {
  const title = page.getByLabel('Title', { exact: true })
  await title.fill('a'.repeat(201))
  await title.press('Enter')

  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Title must be 200 characters or fewer.')
  await expect(page.getByRole('listitem')).toHaveCount(0)
  await page.reload()
  await expect(page.getByText(emptyMessage)).toBeVisible()
})

test('accepts a 200-character title and fits the viewport', async ({ page }) => {
  const viewport = page.viewportSize()
  if (viewport && viewport.width < 600) {
    await page.setViewportSize({ ...viewport, width: 375 })
  }


  const value = 'a'.repeat(200)
  const title = page.getByLabel('Title', { exact: true })
  await title.fill(value)
  await title.press('Enter')

  await expect(page.getByRole('listitem').getByText(value, { exact: true })).toBeVisible()
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
    await page.evaluate(() => window.innerWidth),
  )
})

test('trims titles and allows duplicates', async ({ page }) => {
  const title = page.getByLabel('Title', { exact: true })
  const items = page.getByRole('listitem')

  await title.fill('  padded  ')
  await title.press('Enter')
  await expect(items).toHaveCount(1)
  await expect(items.getByText('padded', { exact: true })).toBeVisible()

  await title.fill('padded')
  await title.press('Enter')
  await expect(items.getByText('padded', { exact: true })).toHaveCount(2)
})

test('renders HTML-like titles as literal text', async ({ page }) => {
  const title = page.getByLabel('Title', { exact: true })
  await title.fill('<b>bold</b>')
  await title.press('Enter')

  const item = page.getByRole('listitem')
  await expect(item.getByText('<b>bold</b>', { exact: true })).toBeVisible()
  expect(await item.evaluate((element) => element.querySelector('b'))).toBeNull()
})

test('a double-click creates only one todo', async ({ page }) => {
  const title = page.getByLabel('Title', { exact: true })
  await title.fill('Add once')
  await page.getByRole('button', { name: 'Add', exact: true }).dblclick()

  const items = page.getByRole('listitem')
  await expect(items.getByText('Add once', { exact: true })).toHaveCount(1)
  await page.reload()
  await expect(items.getByText('Add once', { exact: true })).toHaveCount(1)
})

test('clears the inline error after a valid add', async ({ page }) => {
  const title = page.getByLabel('Title', { exact: true })
  await title.press('Enter')
  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Title is required.')

  await title.fill('Valid title')
  await title.press('Enter')
  await expect(page.getByRole('listitem').getByText('Valid title')).toBeVisible()
  await expect(page.getByRole('main').getByRole('alert')).toHaveCount(0)
  await expect(title).toHaveAttribute('aria-invalid', 'false')
})

test('shows an error and keeps the title when adding fails', async ({ page }) => {
  await page.route('**/api/todos', (route) => route.fulfill({ status: 500, json: {} }))

  const title = page.getByLabel('Title', { exact: true })
  await title.fill('Retry me')
  await title.press('Enter')

  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Could not add the todo. Try again.')
  await expect(title).toHaveValue('Retry me')
  await expect(page.getByRole('listitem')).toHaveCount(0)
})

test('REST rejects whitespace-only and overlong titles without storing them', async ({ page }) => {
  const { request } = page
  for (const title of ['   ', 'a'.repeat(201)]) {
    const response = await request.post('/api/todos', { data: { title } })
    expect(response.status()).toBe(400)
  }

  const response = await request.get('/api/todos')
  expect(response.ok()).toBe(true)
  expect((await response.json()).totalDocs).toBe(0)
})

test('server rejection shows inline error and stores nothing', async ({ page }) => {
  const { request } = page
  await page.route('**/api/todos', (route) => route.fulfill({
    status: 400,
    json: {
      errors: [{
        name: 'ValidationError',
        data: { errors: [{ path: 'title', message: 'Title is required.' }] },
        message: 'The following field is invalid: title',
      }],
    },
  }))

  const title = page.getByLabel('Title', { exact: true })
  await title.fill('Valid')
  await title.press('Enter')

  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Title is required.')
  await expect(title).toHaveAttribute('aria-invalid', 'true')
  await expect(title).toHaveAccessibleDescription('Title is required.')
  await expect(page.getByRole('listitem')).toHaveCount(0)

  const response = await request.get('/api/todos')
  expect(response.ok()).toBe(true)
  expect((await response.json()).totalDocs).toBe(0)
})

test('shows an inline fallback when the server omits validation details', async ({ page }) => {
  await page.route('**/api/todos', (route) => route.fulfill({
    status: 400,
    json: { errors: [{ message: 'The following field is invalid: Title' }] },
  }))

  const title = page.getByLabel('Title', { exact: true })
  await title.fill('Valid')
  await title.press('Enter')

  const message = 'Could not add the todo. Try again.'
  await expect(page.getByRole('main').getByRole('alert')).toHaveText(message)
  await expect(title).toHaveAttribute('aria-invalid', 'true')
  await expect(title).toHaveAccessibleDescription(message)
  await expect(title).toHaveValue('Valid')
  await expect(page.getByRole('listitem')).toHaveCount(0)
})
