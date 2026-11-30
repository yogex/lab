import { expect, test, type Page, type TestInfo } from '@playwright/test'
import { createAccount, resetAccounts, userA, userB, type TestAccount } from '../helpers/accounts'
import { calendarDayContent } from '../helpers/phone'
import { seedLegacyTodos, seedTodos } from '../helpers/seedTodos'
import { signIn } from '../helpers/signIn'

const calendarURL = '/calendar?month=2026-12'
const aliceTitle = 'Alice list item'
const bobTitle = 'Bob list item'

test.beforeEach(async ({ page }) => {
  await resetAccounts()
  await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
})

async function submitAccount(page: Page, action: 'Sign in' | 'Sign up', account: TestAccount) {
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await page.getByLabel('Email', { exact: true }).fill(account.email)
  await page.getByLabel('Password', { exact: true }).fill(account.password)
  await page.getByRole('button', { name: action, exact: true }).click()
  await expect(page).toHaveURL(/\/$/)
}

async function addDatedTodo(page: Page, title: string) {
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await page.getByLabel('Title', { exact: true }).fill(title)
  await page.getByLabel('Due date', { exact: true }).fill('2026-12-05')
  await page.getByRole('button', { name: 'Add', exact: true }).click()
  await expect(page.getByText(title, { exact: true })).toBeVisible()
}

async function expectListTodo(page: Page, title: string, otherTitle: string) {
  await expect(page.getByRole('heading', { name: 'Todos', exact: true })).toBeVisible()
  await expect(page.getByRole('listitem')).toHaveCount(1)
  await expect(page.getByText(title, { exact: true })).toBeVisible()
  await expect(page.getByText(otherTitle, { exact: true })).toHaveCount(0)
}

async function openDecember(page: Page) {
  await page.goto(calendarURL)
  await expect(page.getByRole('heading', { name: 'December 2026', exact: true })).toBeVisible()
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
}

async function expectCalendarTodo(page: Page, testInfo: TestInfo, title: string, otherTitle: string) {
  await openDecember(page)
  const day = await calendarDayContent(page, testInfo, '5 December 2026')
  await expect(day.getByRole('listitem')).toHaveText([title])
  await expect(page.getByText(otherTitle, { exact: true })).toHaveCount(0)
}

async function signOut(page: Page) {
  await page.getByRole('button', { name: 'Sign out', exact: true }).click()
  await expect(page).toHaveURL(/\/sign-in$/)
}

test('each account sees only its own todos on the list and calendar', async ({ page }, testInfo) => {
  await page.goto('/sign-up')
  await submitAccount(page, 'Sign up', userA)
  await addDatedTodo(page, aliceTitle)
  await signOut(page)

  await page.goto('/sign-up')
  await submitAccount(page, 'Sign up', userB)
  await addDatedTodo(page, bobTitle)
  await expectListTodo(page, bobTitle, aliceTitle)
  await expectCalendarTodo(page, testInfo, bobTitle, aliceTitle)
  await signOut(page)

  await submitAccount(page, 'Sign in', userA)
  await expectListTodo(page, aliceTitle, bobTitle)
  await expectCalendarTodo(page, testInfo, aliceTitle, bobTitle)
})

test('legacy todos are hidden from both signed-in pages', async ({ page }) => {
  const title = 'Legacy todo'
  await createAccount(userA)
  await seedLegacyTodos([{ title, dueDate: '2026-12-05' }])
  await signIn(page, userA)

  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Todos', exact: true })).toBeVisible()
  await expect(page.getByText(title, { exact: true })).toHaveCount(0)
  await openDecember(page)
  await expect(page.getByText(title, { exact: true })).toHaveCount(0)
})

test('a mutation from a tab left open after sign-out redirects to sign-in', async ({ context, page }) => {
  const title = 'Shared tab todo'
  const owner = await createAccount(userA)
  await seedTodos(owner, [{ title }])
  await signIn(page, userA)
  const secondPage = await context.newPage()

  for (const tab of [page, secondPage]) {
    await tab.goto('/')
    await expect(tab.locator('[data-hydrated="true"]')).toBeAttached()
    await expect(tab.getByText(title, { exact: true })).toBeVisible()
  }

  await signOut(page)
  const checkbox = secondPage.getByRole('checkbox', { name: `Complete: ${title}` })
  const result = secondPage.waitForResponse((response) => (
    new URL(response.url()).pathname.startsWith('/api/todos/') && response.request().method() === 'PATCH'
  ))
  await checkbox.click()
  expect((await result).status()).toBe(403)
  await expect(secondPage).toHaveURL(/\/sign-in$/)

  await submitAccount(secondPage, 'Sign in', userA)
  await expect(checkbox).toBeVisible()
  await expect(checkbox).not.toBeChecked()
})

test('back navigation after signing out on the calendar cannot restore private todos', async ({ page }, testInfo) => {
  const owner = await createAccount(userA)
  await seedTodos(owner, [{ title: aliceTitle, dueDate: '2026-12-05' }])
  await signIn(page, userA)

  await page.goto('/')
  await expect(page.getByText(aliceTitle, { exact: true })).toBeVisible()
  await openDecember(page)
  const day = await calendarDayContent(page, testInfo, '5 December 2026')
  await expect(day.getByText(aliceTitle, { exact: true })).toBeVisible()
  await signOut(page)

  await page.goBack({ waitUntil: 'commit' })
  await expect(page).toHaveURL(/\/sign-in$/)
  await expect(page.getByText(aliceTitle, { exact: true })).toHaveCount(0)
})
