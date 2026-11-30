import { expect, test, type Locator, type Page, type TestInfo } from '@playwright/test'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { calendarDayContent } from '../helpers/phone'
import { signIn } from '../helpers/signIn'

const title = 'Journey todo'

async function addTodo(page: Page) {
  await page.getByLabel('Title', { exact: true }).fill(title)
  await page.getByLabel('Due date', { exact: true }).fill('2026-12-15')
  await page.getByRole('button', { name: 'Add', exact: true }).click()
  const item = page.getByRole('listitem').filter({
    has: page.getByText(title, { exact: true }),
  })
  await expect(item).toBeVisible()
  return item
}

async function calendarDay(page: Page, testInfo: TestInfo): Promise<Locator> {
  await page.getByRole('navigation', { name: 'Main' })
    .getByRole('link', { name: 'Calendar', exact: true }).click()
  await expect(page.getByRole('heading', { name: 'December 2026', exact: true })).toBeVisible()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  const day = await calendarDayContent(page, testInfo, '15 December 2026')
  await expect(day).toBeVisible()
  return day
}

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  await createAccount(userA)
  await signIn(page, userA)
  await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
  await page.goto('/')
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
})

test('journey: add a todo with a due date and see it in the list and on the calendar', async ({ page }, testInfo) => {
  const item = await addTodo(page)
  await expect(item.getByText(title, { exact: true })).toBeVisible()
  await expect(item.getByText('Due 2026-12-15', { exact: true })).toBeVisible()

  const day = await calendarDay(page, testInfo)
  await expect(day.getByText(title, { exact: true })).toBeVisible()
})

test('journey: complete it and see it struck through in both places', async ({ page }, testInfo) => {
  const item = await addTodo(page)
  const checkbox = item.getByRole('checkbox', { name: 'Complete: Journey todo' })
  await checkbox.click()
  await expect(checkbox).toBeChecked()
  await expect(item.getByText(title, { exact: true })).toHaveCSS('text-decoration-line', 'line-through')

  const day = await calendarDay(page, testInfo)
  await expect(day.getByText(title, { exact: true })).toHaveCSS('text-decoration-line', 'line-through')
})

test('journey: delete it and see it gone from both places', async ({ page }, testInfo) => {
  const item = await addTodo(page)
  await item.getByRole('button', { name: 'Delete: Journey todo' }).click()
  await expect(page.getByText(title, { exact: true })).toHaveCount(0)
  await expect(page.getByText('No todos yet.', { exact: false })).toBeVisible()

  await calendarDay(page, testInfo)
  await expect(page.getByText(title, { exact: true })).toHaveCount(0)
})
