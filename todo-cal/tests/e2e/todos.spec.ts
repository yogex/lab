import { expect, test, type Page } from '@playwright/test'

import { clearTodos, createTodo, listTodos } from './helpers/todos'

const escapeRegExp = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')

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
    let posts = 0
    page.on('request', (req) => {
      if (req.method() === 'POST' && new URL(req.url()).pathname === '/api/todos') posts++
    })
    await newTodoInput(page).fill('Only once')
    // Two submits in the same tick, before React can render the disabled
    // state, so only the re-entry guard can stop the second one.
    await page.locator('form[aria-label="Add todo"]').evaluate((form: HTMLFormElement) => {
      form.requestSubmit()
      form.requestSubmit()
    })
    await expect(todoItems(page)).toHaveCount(1)
    expect(posts).toBe(1)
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

test.describe('US3 complete', () => {
  const title = 'Finish report'
  const checkbox = (page: Page) =>
    page.getByRole('checkbox', { name: `Mark "${title}" complete` })
  const titleText = (page: Page) =>
    todoItems(page).filter({ hasText: title }).locator('.todo-title')

  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
    await createTodo(request, title)
  })

  test('AC4: ticking the checkbox marks the todo complete and strikes it through', async ({
    page,
  }) => {
    await page.goto('/')
    await expect(checkbox(page)).not.toBeChecked()
    await expect(titleText(page)).toHaveCSS('text-decoration-line', 'none')
    await checkbox(page).click()
    await expect(checkbox(page)).toBeChecked()
    await expect(titleText(page)).toHaveCSS('text-decoration-line', 'line-through')
  })

  test('AC4: completed state survives a page reload', async ({ page, request }) => {
    await page.goto('/')
    await checkbox(page).click()
    await expect(checkbox(page)).toBeEnabled()
    await page.reload()
    await expect(checkbox(page)).toBeChecked()
    await expect(titleText(page)).toHaveCSS('text-decoration-line', 'line-through')
    expect((await listTodos(request)).docs[0].completed).toBe(true)
  })

  test('AC4: unticking returns it to not complete and that survives a reload', async ({
    page,
  }) => {
    await page.goto('/')
    await checkbox(page).click()
    await expect(checkbox(page)).toBeEnabled()
    await page.reload()
    await checkbox(page).click()
    await expect(checkbox(page)).not.toBeChecked()
    await expect(checkbox(page)).toBeEnabled()
    await page.reload()
    await expect(checkbox(page)).not.toBeChecked()
    await expect(titleText(page)).toHaveCSS('text-decoration-line', 'none')
  })

  test('AC4: completing a todo does not change its position', async ({ page, request }) => {
    await createTodo(request, 'Newer')
    await page.goto('/')
    await expect(todoItems(page).nth(1)).toContainText(title)
    await checkbox(page).click()
    await expect(checkbox(page)).toBeChecked()
    await expect(todoItems(page).nth(0)).toContainText('Newer')
    await expect(todoItems(page).nth(1)).toContainText(title)
    await page.reload()
    await expect(todoItems(page).nth(0)).toContainText('Newer')
    await expect(todoItems(page).nth(1)).toContainText(title)
  })

  test('AC4: a failed toggle shows an error and leaves the checkbox unchanged', async ({
    page,
    request,
  }) => {
    await page.goto('/')
    await page.route('**/api/todos/*', (route) =>
      route.request().method() === 'PATCH' ? route.fulfill({ status: 500 }) : route.fallback(),
    )
    await checkbox(page).click()
    await expect(appAlert(page)).toHaveText('Could not save. Please try again.')
    await expect(checkbox(page)).not.toBeChecked()
    await expect(titleText(page)).toHaveCSS('text-decoration-line', 'none')
    expect((await listTodos(request)).docs[0].completed).toBe(false)
  })
})

test.describe('US4 delete', () => {
  const deleteButton = (page: Page, title: string) =>
    page.getByRole('button', { name: `Delete "${title}"` })
  const item = (page: Page, title: string) =>
    todoItems(page).filter({ has: page.locator('.todo-title', { hasText: new RegExp(`^${escapeRegExp(title)}$`) }) })

  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
    await createTodo(request, 'A')
    await createTodo(request, 'B')
  })

  test('AC5: deleting a todo removes it from the list and others remain', async ({ page }) => {
    await page.goto('/')
    await deleteButton(page, 'A').click()
    await expect(item(page, 'A')).toHaveCount(0)
    await expect(item(page, 'B')).toBeVisible()
    await expect(todoItems(page)).toHaveCount(1)
  })

  test('AC5: a deleted todo stays gone after reload', async ({ page, request }) => {
    await page.goto('/')
    await deleteButton(page, 'A').click()
    await expect(item(page, 'A')).toHaveCount(0)
    await page.reload()
    await expect(item(page, 'A')).toHaveCount(0)
    await expect(item(page, 'B')).toBeVisible()
    expect((await listTodos(request)).docs.map((d) => d.title)).toEqual(['B'])
  })

  test('AC5: deleting the last todo shows the empty-state message', async ({ page }) => {
    await page.goto('/')
    await deleteButton(page, 'A').click()
    await expect(item(page, 'A')).toHaveCount(0)
    await deleteButton(page, 'B').click()
    await expect(todoItems(page)).toHaveCount(0)
    await expect(page.getByText('No todos yet.')).toBeVisible()
  })

  test('AC5: a failed delete shows an error and keeps the todo', async ({ page, request }) => {
    await page.goto('/')
    await page.route('**/api/todos/*', (route) =>
      route.request().method() === 'DELETE' ? route.fulfill({ status: 500 }) : route.fallback(),
    )
    await deleteButton(page, 'A').click()
    await expect(appAlert(page)).toHaveText('Could not save. Please try again.')
    await expect(item(page, 'A')).toBeVisible()
    await expect(todoItems(page)).toHaveCount(2)
    expect((await listTodos(request)).totalDocs).toBe(2)
  })
})

test.describe('Polish', () => {
  test.beforeEach(async ({ request }) => {
    await clearTodos(request)
  })

  test('AC2: no horizontal scroll and 44px touch targets with a long title', async ({
    page,
    request,
  }) => {
    const long = 'w'.repeat(200)
    await createTodo(request, long)
    await page.goto('/')
    await expect(todoItems(page)).toHaveCount(1)

    const expectNoHorizontalScroll = async () => {
      const overflow = await page.evaluate(() => ({
        scrollWidth: document.documentElement.scrollWidth,
        clientWidth: document.documentElement.clientWidth,
      }))
      expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth)
    }
    // At the project's own viewport, then at the 375px minimum phone width.
    await expectNoHorizontalScroll()
    await page.setViewportSize({ width: 375, height: 812 })
    await expectNoHorizontalScroll()

    const checkboxHitArea = page
      .getByRole('checkbox', { name: `Mark "${long}" complete` })
      .locator('xpath=ancestor::label[1]')
    const targets = [
      checkboxHitArea,
      page.getByRole('form', { name: 'Add todo' }).getByRole('button', { name: 'Add' }),
      page.getByRole('button', { name: `Delete "${long}"` }),
    ]
    for (const target of targets) {
      const box = await target.boundingBox()
      expect(box, 'target is rendered').not.toBeNull()
      expect(box!.width).toBeGreaterThanOrEqual(44)
      expect(box!.height).toBeGreaterThanOrEqual(44)
    }
    const inputBox = await newTodoInput(page).boundingBox()
    expect(inputBox!.height).toBeGreaterThanOrEqual(44)
  })

  test('AC3: markup in a title is shown as plain text', async ({ page }) => {
    await page.goto('/')
    await newTodoInput(page).fill('<b>x</b>')
    await newTodoInput(page).press('Enter')
    await expect(todoItems(page)).toHaveCount(1)
    await expect(todoItems(page).first().locator('.todo-title')).toHaveText('<b>x</b>')
    await expect(todoItems(page).first().locator('b')).toHaveCount(0)
    await page.reload()
    await expect(todoItems(page).first().locator('.todo-title')).toHaveText('<b>x</b>')
    await expect(todoItems(page).first().locator('b')).toHaveCount(0)
  })
})
