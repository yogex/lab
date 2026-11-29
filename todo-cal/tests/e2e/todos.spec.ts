import { expect, test, type Page } from '@playwright/test'

import { clearTodos, createTodo, listTodos } from './helpers/todos'

const todoList = (page: Page) => page.getByRole('list', { name: 'Todos' })
const todoItems = (page: Page) => todoList(page).getByRole('listitem')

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
