import type { Locator, Page } from '@playwright/test'

import { expect, test } from './fixtures'
import { newUserContext } from './helpers/auth'
import { fixClock, isPhoneWidth } from './helpers/layout'

// F4 AC6: two signed-in users side by side, through the UI. A is the fixture
// user (`page`), B has its own browser context. The clock is fixed to
// 2026-11-14, the day the ownerless seed todo is due (scripts/seed-ownerless.ts).

const DAY = '2026-11-14'
const OWNERLESS = 'Ownerless seed todo'

const items = (page: Page) => page.getByRole('list', { name: 'Todos' }).getByRole('listitem')
const cell = (page: Page) => page.locator(`td[data-date="${DAY}"]`)
const panel = (page: Page) => page.getByRole('region', { name: 'Todos on 14 November 2026' })

async function activate(locator: Locator) {
  if (test.info().project.use.hasTouch) await locator.tap()
  else await locator.click()
}

async function addTodo(page: Page, title: string, dueDate?: string) {
  await page.goto('/')
  await page.getByRole('textbox', { name: 'New todo' }).fill(title)
  if (dueDate) await page.getByLabel('Due date (optional)').fill(dueDate)
  await activate(page.getByRole('button', { name: 'Add' }))
  await expect(items(page).filter({ hasText: title })).toHaveCount(1)
}

async function listTitles(page: Page): Promise<string[]> {
  await page.goto('/')
  await expect(page.getByRole('form', { name: 'Add todo' })).toBeVisible()
  return (await page.locator('.todo-list .todo-title').allTextContents()).sort()
}

test.describe('F4 two users', () => {
  let b: Awaited<ReturnType<typeof newUserContext>>

  test.beforeEach(async ({ page, browser, baseURL }, testInfo) => {
    b = await newUserContext(browser, baseURL!, testInfo)
    await fixClock(page)
    await fixClock(b.page)
  })
  test.afterEach(async () => {
    await b.context.close()
  })

  test('AC6: each user sees only their own todos in the list', async ({ page }) => {
    await addTodo(page, 'A first')
    await addTodo(page, 'A second')
    await addTodo(b.page, 'B only')

    expect(await listTitles(page)).toEqual(['A first', 'A second'])
    expect(await listTitles(b.page)).toEqual(['B only'])
  })

  test('AC6: each user sees only their own todos on the calendar', async ({ page }) => {
    await addTodo(page, 'A dated', DAY)
    await addTodo(b.page, 'B dated', DAY)
    await addTodo(b.page, 'B dated too', DAY)

    for (const [p, mine, theirs] of [
      [page, ['A dated'], ['B dated', 'B dated too']],
      [b.page, ['B dated', 'B dated too'], ['A dated']],
    ] as const) {
      await p.goto('/calendar')
      await expect(p.getByRole('heading', { level: 2 })).toHaveText('November 2026')
      await expect(cell(p).locator('.calendar-todos li')).toHaveCount(mine.length)
      for (const title of mine) await expect(cell(p).locator('.calendar-todos')).toContainText(title)
      for (const title of theirs) await expect(cell(p)).not.toContainText(title)
      if (isPhoneWidth(p)) await expect(cell(p).locator('.calendar-count')).toHaveText(String(mine.length))

      await activate(cell(p).getByRole('link'))
      await expect(p).toHaveURL(/\/calendar\?month=2026-11&day=2026-11-14$/)
      await expect(panel(p).getByRole('listitem')).toHaveCount(mine.length)
      for (const title of mine) await expect(panel(p)).toContainText(title)
      for (const title of theirs) await expect(panel(p)).not.toContainText(title)
    }
  })

  test('AC6: the ownerless seed todo appears for neither user', async ({ page }) => {
    await addTodo(page, 'A visible', DAY)
    for (const p of [page, b.page]) {
      await p.goto('/')
      await expect(p.getByRole('form', { name: 'Add todo' })).toBeVisible()
      await expect(p.getByRole('main')).not.toContainText(OWNERLESS)
      await p.goto(`/calendar?month=2026-11&day=${DAY}`)
      await expect(panel(p)).toBeVisible()
      await expect(p.getByRole('main')).not.toContainText(OWNERLESS)
    }
    await expect(panel(b.page)).toContainText('No todos on this day.')
  })

  test('AC6: a change by one user does not appear for the other', async ({ page }) => {
    await addTodo(page, 'Same title')
    await addTodo(page, 'A to delete')
    await addTodo(b.page, 'Same title')

    // A completes and deletes its own todos.
    await page.goto('/')
    await activate(page.getByRole('checkbox', { name: 'Mark "Same title" complete' }))
    await expect(page.getByRole('checkbox', { name: 'Mark "Same title" complete' })).toBeChecked()
    await activate(page.getByRole('button', { name: 'Delete "A to delete"' }))
    await expect(items(page).filter({ hasText: 'A to delete' })).toHaveCount(0)
    await page.reload()
    await expect(page.getByRole('checkbox', { name: 'Mark "Same title" complete' })).toBeChecked()

    // B's list is unchanged after a reload.
    expect(await listTitles(b.page)).toEqual(['Same title'])
    await expect(b.page.getByRole('checkbox', { name: 'Mark "Same title" complete' })).not.toBeChecked()

    // And the other way round: B deletes its todo; A's is still there.
    await activate(b.page.getByRole('button', { name: 'Delete "Same title"' }))
    await expect(items(b.page)).toHaveCount(0)
    expect(await listTitles(page)).toEqual(['Same title'])
  })
})
