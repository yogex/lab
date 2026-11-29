import { expect, test, type Page } from '@playwright/test'

import { clearTodos, createTodo, listTodos } from './helpers/todos'

const todoList = (page: Page) => page.getByRole('list', { name: 'Todos' })
const todoItems = (page: Page) => todoList(page).getByRole('listitem')

// Scope to the app: Next.js also renders a route announcer with role="alert".
const appAlert = (page: Page) => page.locator('main').getByRole('alert')
const newTodoInput = (page: Page) => page.getByRole('textbox', { name: 'New todo' })
const addButton = (page: Page) =>
  page.getByRole('form', { name: 'Add todo' }).getByRole('button', { name: 'Add' })

type ErrorBody = { errors: { data?: { errors?: { path: string; message: string }[] } }[] }
const fieldMessages = (body: ErrorBody) =>
  body.errors.flatMap((e) => e.data?.errors ?? []).map((e) => e.message)

test.describe('US1 list', () => {
  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
  })

  test('AC2: shows the empty-state message when there are no todos', async ({ page }) => {
    await page.goto('/')
    await expect(page.getByText('No todos yet.')).toBeVisible()
    await expect(todoItems(page)).toHaveCount(0)
  })

  test('AC2: lists todos newest first', async ({ page, request }) => {
    await createTodo(request, 'A')
    await createTodo(request, 'B')
    await page.goto('/')
    await expect(todoItems(page)).toHaveCount(2)
    await expect(todoItems(page).nth(0)).toContainText('B')
    await expect(todoItems(page).nth(1)).toContainText('A')
    await expect(page.getByText('No todos yet.')).toHaveCount(0)
  })

  test('AC1: server rejects an empty or whitespace-only title', async ({ request }) => {
    for (const title of ['', '   ', ' \t ']) {
      const res = await request.post('/api/todos', { data: { title } })
      expect(res.status()).toBe(400)
      expect(fieldMessages(await res.json())).toContain('Title is required')
    }
    const missing = await request.post('/api/todos', { data: {} })
    expect(missing.status()).toBe(400)
    expect((await listTodos(request)).totalDocs).toBe(0)
  })

  test('AC1: server rejects a 201-character title', async ({ request }) => {
    const res = await request.post('/api/todos', { data: { title: 'x'.repeat(201) } })
    expect(res.status()).toBe(400)
    expect(fieldMessages(await res.json())).toContain('Title must be 200 characters max')
    expect((await listTodos(request)).totalDocs).toBe(0)
  })

  test('AC1: server accepts a 200-character title', async ({ request }) => {
    const res = await request.post('/api/todos', { data: { title: 'x'.repeat(200) } })
    expect(res.status()).toBe(201)
  })

  test('AC1: server trims the title and defaults completed to false', async ({ request }) => {
    const res = await request.post('/api/todos', { data: { title: '  Trim me  ' } })
    expect(res.status()).toBe(201)
    const { doc } = await res.json()
    expect(doc.title).toBe('Trim me')
    expect(doc.completed).toBe(false)
  })
})

test.describe('US2 add', () => {
  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
  })

  test('AC3: adds a todo by pressing Enter without a full page reload', async ({ page }) => {
    await page.goto('/')
    await page.evaluate(() => {
      ;(window as unknown as { __noReload: boolean }).__noReload = true
    })
    await newTodoInput(page).fill('Buy milk')
    await newTodoInput(page).press('Enter')
    await expect(todoItems(page).first()).toContainText('Buy milk')
    expect(
      await page.evaluate(() => (window as unknown as { __noReload?: boolean }).__noReload),
    ).toBe(true)
    await expect(newTodoInput(page)).toHaveValue('')
    await expect(newTodoInput(page)).toBeFocused()
    await page.reload()
    await expect(todoItems(page).first()).toContainText('Buy milk')
  })

  test('AC3: adds a todo with the Add button without a full page reload', async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Existing')
    await page.goto('/')
    await page.evaluate(() => {
      ;(window as unknown as { __noReload: boolean }).__noReload = true
    })
    await newTodoInput(page).fill('Call Bob')
    await addButton(page).click()
    await expect(todoItems(page)).toHaveCount(2)
    await expect(todoItems(page).nth(0)).toContainText('Call Bob')
    await expect(todoItems(page).nth(1)).toContainText('Existing')
    expect(
      await page.evaluate(() => (window as unknown as { __noReload?: boolean }).__noReload),
    ).toBe(true)
    await expect(newTodoInput(page)).toHaveValue('')
    await page.reload()
    await expect(todoItems(page).nth(0)).toContainText('Call Bob')
  })

  test('AC3: rejects an empty title with a visible message', async ({ page, request }) => {
    await page.goto('/')
    await newTodoInput(page).press('Enter')
    await expect(appAlert(page)).toHaveText('Title is required')
    await expect(todoItems(page)).toHaveCount(0)

    await newTodoInput(page).fill('   \t')
    await addButton(page).click()
    await expect(appAlert(page)).toHaveText('Title is required')
    await expect(todoItems(page)).toHaveCount(0)
    expect((await listTodos(request)).totalDocs).toBe(0)
  })

  test('AC3: rejects a title over 200 characters with a visible message', async ({
    page,
    request,
  }) => {
    await page.goto('/')
    await expect(newTodoInput(page)).not.toHaveAttribute('maxlength')
    await newTodoInput(page).fill('y'.repeat(201))
    await newTodoInput(page).press('Enter')
    await expect(appAlert(page)).toHaveText('Title must be 200 characters max')
    await expect(todoItems(page)).toHaveCount(0)
    expect((await listTodos(request)).totalDocs).toBe(0)
  })

  test('AC3: validation message clears after a valid submit', async ({ page }) => {
    await page.goto('/')
    await newTodoInput(page).press('Enter')
    await expect(appAlert(page)).toHaveText('Title is required')
    await newTodoInput(page).fill('Valid one')
    await newTodoInput(page).press('Enter')
    await expect(todoItems(page).first()).toContainText('Valid one')
    await expect(appAlert(page)).toHaveCount(0)
  })

  test('AC3: rapid repeated Enter creates only one todo', async ({ page, request }) => {
    await page.goto('/')
    await newTodoInput(page).fill('Only once')
    await newTodoInput(page).press('Enter')
    await newTodoInput(page).press('Enter', { timeout: 1000 }).catch(() => {})
    await expect(todoItems(page)).toHaveCount(1)
    await expect(newTodoInput(page)).toBeEnabled()
    expect((await listTodos(request)).totalDocs).toBe(1)
  })

  test('AC3: shows an error and leaves the list unchanged when the server fails', async ({
    page,
    request,
  }) => {
    await createTodo(request, 'Keep me')
    await page.goto('/')
    await page.route('**/api/todos', (route) =>
      route.request().method() === 'POST' ? route.fulfill({ status: 500 }) : route.fallback(),
    )
    await newTodoInput(page).fill('Will fail')
    await newTodoInput(page).press('Enter')
    await expect(appAlert(page)).toHaveText('Could not save. Please try again.')
    await expect(todoItems(page)).toHaveCount(1)
    await expect(todoItems(page).first()).toContainText('Keep me')
    await expect(newTodoInput(page)).toHaveValue('Will fail')
    expect((await listTodos(request)).totalDocs).toBe(1)
  })
})
