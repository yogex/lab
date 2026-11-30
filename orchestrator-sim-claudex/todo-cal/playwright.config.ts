import { defineConfig, devices } from '@playwright/test'

const PORT = Number(process.env.E2E_PORT || 3100)

// Desktop and phone, each on Chromium and WebKit. The app is a production build
// (`pnpm build` runs before e2e in the checks), started fresh for the run.
export default defineConfig({
  testDir: './tests/e2e',
  forbidOnly: !!process.env.CI,
  retries: 0, // a retry would hide a flaky test; flakes must fail
  // All four projects share one SQLite file.
  workers: 1,
  fullyParallel: false,
  reporter: [['list'], ['json', { outputFile: 'test-results/e2e.json' }]],
  use: { baseURL: `http://localhost:${PORT}`, trace: 'retain-on-failure' },
  projects: [
    { name: 'desktop-chromium', grepInvert: /@phone\b/, use: { ...devices['Desktop Chrome'] } },
    { name: 'phone-chromium', grepInvert: /@desktop\b/, use: { ...devices['Pixel 7'] } },
    { name: 'desktop-webkit', grepInvert: /@phone\b/, use: { ...devices['Desktop Safari'] } },
    { name: 'phone-webkit', grepInvert: /@desktop\b/, use: { ...devices['iPhone 14'] } },
  ],
  webServer: {
    command: `pnpm start -p ${PORT}`,
    url: `http://localhost:${PORT}`,
    reuseExistingServer: false,
    timeout: 120_000,
  },
})
