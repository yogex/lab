import { test as base, expect } from '@playwright/test'

import { newCredentials, signUpViaApi, type AuthUser } from './helpers/auth'

// F4 e2e fixture (specs/004-user-auth research.md R11). By default every test runs
// as its own fresh signed-in user. `request` is the browser context's request, so
// `page` and the REST helpers share one cookie jar. Use
// `test.use({ signedIn: false })` for signed-out tests (then `user` is null).

type Options = { signedIn: boolean }
type Fixtures = { user: AuthUser | null }

export const test = base.extend<Options & Fixtures>({
  signedIn: [true, { option: true }],
  request: async ({ context }, provide) => {
    await provide(context.request)
  },
  user: [
    async ({ signedIn, context }, provide, testInfo) => {
      if (!signedIn) {
        await provide(null)
        return
      }
      const creds = newCredentials(testInfo)
      const id = await signUpViaApi(context.request, creds)
      await provide({ id, ...creds })
    },
    { auto: true },
  ],
})

export { expect }
