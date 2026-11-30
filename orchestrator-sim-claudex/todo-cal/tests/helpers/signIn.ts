import { expect, type Page } from '@playwright/test'
import type { TestAccount } from './accounts'

export async function signIn(page: Page, account: TestAccount): Promise<void> {
  await expect(await page.request.post('/api/users/login', { data: account })).toBeOK()
}
