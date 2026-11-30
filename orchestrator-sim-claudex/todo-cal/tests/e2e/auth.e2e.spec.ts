import { expect, test, type Page } from '@playwright/test'
import { getPayload } from 'payload'
import config from '../../src/payload.config.js'
import { createAccount, resetAccounts, userA, type TestAccount } from '../helpers/accounts'
import { signIn } from '../helpers/signIn'

const TITLE = 'Alice private todo'

test.beforeEach(async () => {
  await resetAccounts()
})

async function submitCredentials(page: Page, action: 'Sign up' | 'Sign in', account: TestAccount) {
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await page.getByLabel('Email', { exact: true }).fill(account.email)
  await page.getByLabel('Password', { exact: true }).fill(account.password)
  await page.getByRole('button', { name: action, exact: true }).click()
}

async function addTodo(page: Page) {
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
  await page.getByLabel('Title', { exact: true }).fill(TITLE)
  await page.getByRole('button', { name: 'Add', exact: true }).click()
  await expect(page.getByText(TITLE, { exact: true })).toBeVisible()
}

test('guards todo pages and keeps todo data out of signed-out responses', async ({ browser, page, baseURL }) => {
  for (const path of ['/', '/calendar', '/calendar?month=2026-12']) {
    await page.goto(path)
    await expect(page).toHaveURL(/\/sign-in$/)
    await expect(page.getByRole('heading', { name: 'Sign in', exact: true })).toBeVisible()
  }

  const otherContext = await browser.newContext({ baseURL })
  try {
    const otherPage = await otherContext.newPage()
    await otherPage.goto('/sign-up')
    await submitCredentials(otherPage, 'Sign up', userA)
    await expect(otherPage).toHaveURL(/\/$/)
    await addTodo(otherPage)

    const response = await page.request.get('/')
    expect(response.url()).toMatch(/\/sign-in$/)
    expect(await response.text()).not.toContain(TITLE)
  } finally {
    await otherContext.close()
  }
})

test('signs up with a normalized email, signs out and signs back in', async ({ page }) => {
  await page.goto('/sign-in')
  await page.getByRole('link', { name: 'Sign up', exact: true }).click()
  await expect(page.getByRole('heading', { name: 'Sign up', exact: true })).toBeVisible()
  await expect(page.getByRole('link', { name: 'Sign in', exact: true })).toBeVisible()
  await submitCredentials(page, 'Sign up', { ...userA, email: ' Alice@Example.COM ' })
  await expect(page).toHaveURL(/\/$/)
  await expect(page.getByRole('heading', { name: 'Todos', exact: true })).toBeVisible()
  await expect(page.getByText('No todos yet. Add your first one above.')).toBeVisible()
  await expect(page.getByRole('button', { name: 'Sign out' })).toBeVisible()
  await addTodo(page)

  await page.getByRole('button', { name: 'Sign out' }).click()
  await expect(page).toHaveURL(/\/sign-in$/)
  await page.goBack()
  await expect(page).toHaveURL(/\/sign-in$/)
  await expect(page.getByText(TITLE, { exact: true })).toHaveCount(0)
  await page.goto('/calendar')
  await expect(page).toHaveURL(/\/sign-in$/)

  await submitCredentials(page, 'Sign in', userA)
  await expect(page).toHaveURL(/\/$/)
  await expect(page.getByText(TITLE, { exact: true })).toBeVisible()
})

test('reports a duplicate email on its field without creating another account', async ({ page }) => {
  await createAccount(userA)
  await page.goto('/sign-up')
  await submitCredentials(page, 'Sign up', { ...userA, email: 'ALICE@example.com' })
  await expect(page.getByRole('main').getByRole('alert')).toHaveText('An account with this email already exists.')
  await expect(page.getByLabel('Email', { exact: true })).toHaveAccessibleDescription(
    'An account with this email already exists.',
  )
  const payload = await getPayload({ config })
  const count = await payload.count({ collection: 'users', where: { email: { equals: userA.email } } })
  expect(count.totalDocs).toBe(1)
})

test('rejects a short password and an email with markup on their fields', async ({ page }) => {
  await page.goto('/sign-up')
  await submitCredentials(page, 'Sign up', { ...userA, password: 'short' })

  const password = page.getByLabel('Password', { exact: true })
  await expect(password).toHaveAttribute('aria-invalid', 'true')
  await expect(password).toHaveAccessibleDescription('Password must be at least 8 characters.')
  await expect(page).toHaveURL(/\/sign-up$/)
  const payload = await getPayload({ config })
  expect((await payload.count({ collection: 'users' })).totalDocs).toBe(0)

  await submitCredentials(page, 'Sign up', { ...userA, email: '<b>x</b>@example.com' })
  await expect(page.getByRole('main').getByRole('alert')).toHaveText('Enter a valid email address.')
  await expect(page.locator('form b')).toHaveCount(0)
})

test('shows the same error for a wrong password, unknown email and locked account', async ({ page }) => {
  await createAccount(userA)
  await page.goto('/sign-in')
  const wrongPassword = { ...userA, password: 'wrong-password' }
  const attempts = [
    wrongPassword,
    { ...wrongPassword, email: 'nobody@example.com' },
    ...Array<TestAccount>(4).fill(wrongPassword),
    userA,
  ]
  for (const account of attempts) {
    const response = page.waitForResponse((result) =>
      new URL(result.url()).pathname === '/api/users/login' && result.request().method() === 'POST',
    )
    await submitCredentials(page, 'Sign in', account)
    expect((await response).status()).toBe(401)
    await expect(page.getByRole('main').getByRole('alert')).toHaveText('Email or password is incorrect')
    await expect(page).toHaveURL(/\/sign-in$/)
  }
})

test('redirects signed-in visitors away from both auth forms', async ({ page }) => {
  await createAccount(userA)
  await signIn(page, userA)
  for (const path of ['/sign-in', '/sign-up']) {
    await page.goto(path)
    await expect(page).toHaveURL(/\/$/)
  }
})

test('requires a valid session after a reload and for the calendar', async ({ context, page, baseURL }) => {
  await createAccount(userA)
  await signIn(page, userA)
  await page.goto('/')
  await expect(page.getByRole('heading', { name: 'Todos', exact: true })).toBeVisible()

  await context.clearCookies()
  await page.reload()
  await expect(page).toHaveURL(/\/sign-in$/)

  if (!baseURL) throw new Error('Playwright baseURL is required')
  await context.addCookies([{ name: 'payload-token', value: 'garbage', url: baseURL }])
  await page.goto('/calendar')
  await expect(page).toHaveURL(/\/sign-in$/)
})

test('refuses admin access to a signed-in user', async ({ page }) => {
  await createAccount(userA)
  await signIn(page, userA)
  await page.goto('/')
  await addTodo(page)
  await page.goto('/admin')
  await expect(page).toHaveURL(/\/admin\/unauthorized/)
  await expect(page.getByText(TITLE, { exact: true })).toHaveCount(0)
})
