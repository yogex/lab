import { randomBytes } from 'node:crypto'

import {
  devices,
  expect,
  type APIRequestContext,
  type Browser,
  type BrowserContext,
  type Page,
  type PlaywrightWorkerArgs,
  type TestInfo,
} from '@playwright/test'

// F4 e2e auth helpers (specs/004-user-auth research.md R11). Credentials are
// generated at runtime; no password is written in the test code (FR-018).

export type Credentials = { email: string; password: string }
export type AuthUser = Credentials & { id: number }

/** Fresh unique credentials for this project, e.g. `e2e-phone-1a2b3c4d5e6f@example.test`. */
export function newCredentials(testInfo: TestInfo): Credentials {
  const project = testInfo.project.name.replace(/[^a-z0-9-]/gi, '').toLowerCase() || 'test'
  return {
    email: `e2e-${project}-${randomBytes(6).toString('hex')}@example.test`,
    password: randomBytes(12).toString('base64url').slice(0, 16),
  }
}

/** Create the account through REST, then sign in (the cookie lands in `request`'s jar). */
export async function signUpViaApi(request: APIRequestContext, creds: Credentials): Promise<number> {
  const created = await request.post('/api/users', { data: creds })
  expect(created.status(), `sign-up failed for ${creds.email}: ${await created.text()}`).toBe(201)
  const login = await request.post('/api/users/login', { data: creds })
  expect(login.status(), `login failed for ${creds.email}`).toBe(200)
  const body = (await login.json()) as { user: { id: number } }
  return body.user.id
}

/** Sign in through the `/sign-in` form and wait for the list. */
export async function signInViaUi(page: Page, creds: Credentials): Promise<void> {
  await page.goto('/sign-in')
  await page.getByRole('textbox', { name: 'Email' }).fill(creds.email)
  await page.getByLabel('Password').fill(creds.password)
  await page.getByRole('button', { name: 'Sign in' }).click()
  await expect(page).not.toHaveURL(/\/sign-in/)
}

/** Context options for the running project's device (viewport, touch, user agent). */
function projectDevice(testInfo: TestInfo) {
  const name = testInfo.project.name
  const device =
    name === 'phone' ? devices['Pixel 7'] : name === 'phone-webkit' ? devices['iPhone 13'] : devices['Desktop Chrome']
  const { defaultBrowserType: _ignored, ...options } = device
  return options
}

/** A second, separately signed-in user with its own browser context (two-user tests). */
export async function newUserContext(
  browser: Browser,
  baseURL: string,
  testInfo: TestInfo,
): Promise<{ context: BrowserContext; page: Page; request: APIRequestContext; creds: Credentials; userId: number }> {
  const context = await browser.newContext({ ...projectDevice(testInfo), baseURL })
  const creds = newCredentials(testInfo)
  const userId = await signUpViaApi(context.request, creds)
  const page = await context.newPage()
  return { context, page, request: context.request, creds, userId }
}

/** A REST client with no session cookie. */
export async function anonRequest(
  playwright: PlaywrightWorkerArgs['playwright'],
  baseURL: string,
): Promise<APIRequestContext> {
  return playwright.request.newContext({ baseURL })
}
