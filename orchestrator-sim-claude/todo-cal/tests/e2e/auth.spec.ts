import type { Page } from '@playwright/test'

import { expect, test } from './fixtures'
import { anonRequest, newCredentials, signUpViaApi, type Credentials } from './helpers/auth'
import { expectMinTarget, expectNoHorizontalScroll, setPhone375 } from './helpers/layout'

// F4 sign-up, sign-in, sign-out and page gating (specs/004-user-auth, AC1/AC2;
// contracts/auth-pages-ui.md).

const SIGN_IN_FAILED = 'Email or password is incorrect.'

/** The form message (`main` scope: Next's route announcer is also role=alert). */
function alertOf(page: Page) {
  return page.getByRole('main').getByRole('alert')
}
function emailInput(page: Page) {
  return page.getByRole('textbox', { name: 'Email' })
}
function passwordInput(page: Page) {
  return page.getByLabel('Password', { exact: true })
}

/** Click the form's submit button and wait until the server action has answered. */
async function submitToServer(page: Page, button: string): Promise<void> {
  const answered = page.waitForResponse((r) => r.request().method() === 'POST' && !r.url().includes('/api/'))
  await page.getByRole('button', { name: button }).click()
  await answered
}

async function fillSignIn(page: Page, email: string, password: string) {
  await emailInput(page).fill(email)
  await passwordInput(page).fill(password)
}

/** Create an account from a separate, cookie-less REST client (the page stays signed out). */
async function createAccount(playwright: Parameters<typeof anonRequest>[0], baseURL: string, creds: Credentials) {
  const anon = await anonRequest(playwright, baseURL)
  await signUpViaApi(anon, creds)
  await anon.dispose()
}

test.describe('F4 sign-up and sign-in', () => {
  test.use({ signedIn: false })

  test('AC1: sign-up with a new email signs in and lands on an empty list', async ({ page }, testInfo) => {
    const creds = newCredentials(testInfo)
    await page.goto('/sign-up')
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Create account')
    await expect(passwordInput(page)).toHaveAttribute('autocomplete', 'new-password')
    await expect(page.getByText('At least 8 characters.')).toBeVisible()
    await fillSignIn(page, creds.email, creds.password)
    await page.getByRole('button', { name: 'Create account' }).click()
    await expect(page).toHaveURL(/\/$/)
    await expect(page.getByText('No todos yet.')).toBeVisible()
    await expect(page.getByRole('banner').getByText(creds.email)).toBeVisible()
  })

  test('AC1: sign-up with an existing email in another case shows the email-taken message and creates no account', async ({
    page,
    playwright,
    baseURL,
  }, testInfo) => {
    const creds = newCredentials(testInfo)
    await createAccount(playwright, baseURL!, creds)
    const other = newCredentials(testInfo)

    await page.goto('/sign-up')
    await fillSignIn(page, `  ${creds.email.toUpperCase()} `, other.password)
    await submitToServer(page, 'Create account')
    await expect(alertOf(page)).toHaveText('An account with this email already exists.')
    await expect(page).toHaveURL(/\/sign-up/)

    const anon = await anonRequest(playwright, baseURL!)
    expect((await anon.post('/api/users/login', { data: creds })).status()).toBe(200)
    // The second password was never stored: there is still exactly the one account.
    expect((await anon.post('/api/users/login', { data: { email: creds.email, password: other.password } })).status()).toBe(401)
    await anon.dispose()
  })

  test('AC1: sign-up validates empty or malformed email and a short password', async ({ page }, testInfo) => {
    const creds = newCredentials(testInfo)
    await page.goto('/sign-up')
    const alert = alertOf(page)

    await passwordInput(page).fill(creds.password)
    await page.getByRole('button', { name: 'Create account' }).click()
    await expect(alert).toHaveText('Enter your email.')
    await expect(passwordInput(page)).toHaveValue('')

    await fillSignIn(page, 'not-an-email', creds.password)
    await page.getByRole('button', { name: 'Create account' }).click()
    await expect(alert).toHaveText('Enter a valid email address.')
    await expect(emailInput(page)).toHaveValue('not-an-email')
    await expect(passwordInput(page)).toHaveValue('')

    await fillSignIn(page, creds.email, '')
    await page.getByRole('button', { name: 'Create account' }).click()
    await expect(alert).toHaveText('Enter a password.')

    await fillSignIn(page, creds.email, creds.password.slice(0, 7))
    await page.getByRole('button', { name: 'Create account' }).click()
    await expect(alert).toHaveText('Password must be at least 8 characters.')
    await expect(emailInput(page)).toHaveValue(creds.email)
    await expect(passwordInput(page)).toHaveValue('')
    await expect(page).toHaveURL(/\/sign-up/)
  })

  test('AC1: sign-in with correct credentials lands on the list', async ({ page, playwright, baseURL }, testInfo) => {
    const creds = newCredentials(testInfo)
    await createAccount(playwright, baseURL!, creds)
    await page.goto('/sign-in')
    await expect(page.getByRole('heading', { level: 1 })).toHaveText('Sign in')
    await expect(passwordInput(page)).toHaveAttribute('autocomplete', 'current-password')
    await fillSignIn(page, creds.email, creds.password)
    await page.getByRole('button', { name: 'Sign in' }).click()
    await expect(page).toHaveURL(/\/$/)
    await expect(page.getByText('No todos yet.')).toBeVisible()
    await expect(page.getByRole('banner').getByText(creds.email)).toBeVisible()
  })

  test('AC1: wrong password and unknown email show the same single message', async ({ page, playwright, baseURL }, testInfo) => {
    const creds = newCredentials(testInfo)
    await createAccount(playwright, baseURL!, creds)

    async function attempt(email: string, password: string) {
      await page.goto('/sign-in')
      await fillSignIn(page, email, password)
      await submitToServer(page, 'Sign in')
      await expect(alertOf(page)).toHaveText(SIGN_IN_FAILED)
      await expect(page).toHaveURL(/\/sign-in/)
      return {
        alerts: await alertOf(page).allTextContents(),
        emailInvalid: await emailInput(page).getAttribute('aria-invalid'),
        passwordInvalid: await passwordInput(page).getAttribute('aria-invalid'),
      }
    }

    const wrongPassword = await attempt(creds.email, `${creds.password}x`)
    const unknownEmail = await attempt(newCredentials(testInfo).email, creds.password)
    expect(wrongPassword.alerts).toEqual([SIGN_IN_FAILED])
    expect(unknownEmail).toEqual(wrongPassword)
  })

  test('AC1: a locked account shows the same message as a wrong password', async ({ page, playwright, baseURL }, testInfo) => {
    const creds = newCredentials(testInfo)
    await createAccount(playwright, baseURL!, creds)
    await page.goto('/sign-in')
    for (let i = 0; i < 6; i++) {
      await fillSignIn(page, creds.email, `${creds.password}-wrong`)
      await submitToServer(page, 'Sign in')
      await expect(alertOf(page)).toHaveText(SIGN_IN_FAILED)
    }
    await fillSignIn(page, creds.email, creds.password)
    await submitToServer(page, 'Sign in')
    await expect(alertOf(page)).toHaveText(SIGN_IN_FAILED)
    await expect(page).toHaveURL(/\/sign-in/)
  })

  test('AC1: sign-in validates an empty email or password', async ({ page }, testInfo) => {
    const creds = newCredentials(testInfo)
    await page.goto('/sign-in')
    await passwordInput(page).fill(creds.password)
    await page.getByRole('button', { name: 'Sign in' }).click()
    await expect(alertOf(page)).toHaveText('Enter your email.')

    await fillSignIn(page, creds.email, '')
    await page.getByRole('button', { name: 'Sign in' }).click()
    await expect(alertOf(page)).toHaveText('Enter a password.')
    await expect(emailInput(page)).toHaveValue(creds.email)
    await expect(page).toHaveURL(/\/sign-in/)
  })
})

test.describe('F4 sign-out and header', () => {
  test('AC1: the header shows the signed-in email and a Sign out button at least 44×44', async ({ page, context }, testInfo) => {
    await page.goto('/')
    const banner = page.getByRole('banner')
    await expect(banner.getByRole('navigation', { name: 'Main' })).toBeVisible()
    await expectMinTarget(banner.getByRole('button', { name: 'Sign out' }))

    // A 60-character email wraps instead of making the page scroll at 375px.
    const base = newCredentials(testInfo)
    const local = base.email.split('@')[0]
    const longEmail = `${local}${'x'.repeat(60 - '@example.test'.length - local.length)}@example.test`
    expect(longEmail).toHaveLength(60)
    await signUpViaApi(context.request, { email: longEmail, password: base.password })
    await setPhone375(page)
    await page.goto('/')
    await expect(banner.locator('.site-user')).toHaveText(longEmail)
    await expectMinTarget(banner.getByRole('button', { name: 'Sign out' }))
    await expectNoHorizontalScroll(page)
  })

  test('AC1: signed-out pages show the app name without the Main nav or Sign out', async ({ page, context }) => {
    await context.clearCookies()
    for (const path of ['/sign-in', '/sign-up']) {
      await page.goto(path)
      const banner = page.getByRole('banner')
      await expect(banner.getByText('Todo + Calendar')).toBeVisible()
      await expect(banner.getByRole('navigation', { name: 'Main' })).toHaveCount(0)
      await expect(page.getByRole('button', { name: 'Sign out' })).toHaveCount(0)
    }
  })

  test('AC1: sign out clears the session and the old cookie gets no todos', async ({ page, context, playwright, baseURL }) => {
    await page.goto('/')
    const token = (await context.cookies()).find((c) => c.name === 'payload-token')
    expect(token, 'signed-in session cookie').toBeTruthy()
    expect(token!.httpOnly).toBe(true)

    await page.getByRole('button', { name: 'Sign out' }).click()
    await expect(page).toHaveURL(/\/sign-in/)
    await page.goto('/')
    await expect(page).toHaveURL(/\/sign-in\?next=%2F$/)

    const old = await playwright.request.newContext({
      baseURL,
      extraHTTPHeaders: { cookie: `payload-token=${token!.value}` },
    })
    const list = await old.get('/api/todos')
    if (list.status() !== 403) {
      expect(list.status()).toBe(200)
      expect(((await list.json()) as { docs: unknown[] }).docs).toHaveLength(0)
    }
    const me = await old.get('/api/users/me')
    expect(((await me.json()) as { user: unknown }).user).toBeNull()
    await old.dispose()
  })
  test('AC1: a list action after the session ends shows the session-ended message', async ({ page, context }) => {
    await page.goto('/')
    await expect(page.getByRole('form', { name: 'Add todo' })).toBeVisible()
    await context.clearCookies()
    await page.getByRole('textbox', { name: 'New todo' }).fill('After expiry')
    await page.getByRole('button', { name: 'Add' }).click()
    await expect(alertOf(page)).toContainText('Your session has ended. Please sign in again.')
    await expect(alertOf(page).getByRole('link', { name: 'Sign in' })).toHaveAttribute('href', '/sign-in?next=/')
  })
})

test.describe('F4 page gating', () => {
  test.describe('signed out', () => {
    test.use({ signedIn: false })

    test('AC2: signed-out visitors to / are redirected to sign-in with no todo data', async ({ page, request }) => {
      const raw = await request.get('/', { maxRedirects: 0 })
      expect(raw.status()).toBeGreaterThanOrEqual(300)
      expect(raw.status()).toBeLessThan(400)
      expect(raw.headers()['location']).toMatch(/\/sign-in\?next=%2F$/)
      expect(await raw.text()).not.toContain('todo-list')

      await page.goto('/')
      await expect(page).toHaveURL(/\/sign-in\?next=%2F$/)
      await expect(page.locator('.todo-list')).toHaveCount(0)
    })

    test('AC2: signed-out visitors to /calendar and /calendar?month=2026-12 are redirected to sign-in', async ({ page, request }) => {
      for (const path of ['/calendar', '/calendar?month=2026-12', '/calendar?month=2026-12&day=2026-12-03']) {
        const raw = await request.get(path, { maxRedirects: 0 })
        expect(raw.status(), path).toBeGreaterThanOrEqual(300)
        expect(raw.status(), path).toBeLessThan(400)
        expect(raw.headers()['location'], path).toContain('/sign-in?next=' + encodeURIComponent(path))
        await page.goto(path)
        await expect(page).toHaveURL(new RegExp('/sign-in\\?next=' + encodeURIComponent(path).replace(/[.?*+^$()[\]{}|\\]/g, '\\$&') + '$'))
        await expect(page.locator('.calendar-grid')).toHaveCount(0)
      }
    })

    test('AC2: after sign-in the visitor returns to /calendar?month=2026-12', async ({ page, playwright, baseURL }, testInfo) => {
      const creds = newCredentials(testInfo)
      await createAccount(playwright, baseURL!, creds)
      await page.goto('/calendar?month=2026-12')
      await expect(page).toHaveURL(/\/sign-in\?next=/)
      await fillSignIn(page, creds.email, creds.password)
      await page.getByRole('button', { name: 'Sign in' }).click()
      await expect(page).toHaveURL(/\/calendar\?month=2026-12$/)
      await expect(page.getByRole('heading', { level: 1 })).toHaveText('Calendar')
    })

    test('AC2: an unsafe next such as //evil.test lands on / after sign-in', async ({ page, playwright, baseURL }, testInfo) => {
      const creds = newCredentials(testInfo)
      await createAccount(playwright, baseURL!, creds)
      await page.goto('/sign-in?next=' + encodeURIComponent('//evil.test'))
      await expect(page.locator('input[name="next"]')).toHaveValue('/')
      await fillSignIn(page, creds.email, creds.password)
      await page.getByRole('button', { name: 'Sign in' }).click()
      await expect(page).toHaveURL(new RegExp('^' + baseURL!.replace(/[.]/g, '\\.') + '/$'))
    })
  })

  test('AC2: signed-in visitors to /sign-in and /sign-up are sent to /', async ({ page }) => {
    for (const path of ['/sign-in', '/sign-up', '/sign-in?next=%2Fcalendar']) {
      await page.goto(path)
      await expect(page, path).toHaveURL(/\/$/)
      await expect(page.getByRole('form', { name: 'Add todo' })).toBeVisible()
    }
  })
})
