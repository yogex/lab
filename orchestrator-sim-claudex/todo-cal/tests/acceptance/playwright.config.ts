import { defineConfig } from '@playwright/test'

// Protected acceptance tests (issue #56). API only: no browser. Runs against the production build.
const PORT = Number(process.env.ACCEPTANCE_PORT || 3200)

export default defineConfig({
  testDir: '.',
  testMatch: '**/*.acceptance.spec.ts',
  forbidOnly: true,
  retries: 0,
  workers: 1,
  fullyParallel: false,
  timeout: 60_000,
  globalSetup: './global-setup.ts',
  globalTeardown: './global-teardown.ts',
  reporter: [['list'], ['json', { outputFile: '../../test-results/acceptance.json' }]],
  use: { baseURL: `http://localhost:${PORT}` },
  webServer: {
    command: `pnpm start -p ${PORT}`,
    cwd: '../..',
    url: `http://localhost:${PORT}`,
    reuseExistingServer: false,
    timeout: 120_000,
  },
})
