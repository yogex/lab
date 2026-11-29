import { defineConfig, devices } from '@playwright/test'

// Desktop and phone sizes. Locally only Chromium is available (WebKit download is
// blocked in the build container), so phone size is emulated in Chromium.
// CI sets PW_WEBKIT=1 to add a real WebKit phone project.
const PORT = Number(process.env.E2E_PORT || 3100)

export default defineConfig({
  testDir: './tests/e2e',
  fullyParallel: false,
  workers: 1,
  forbidOnly: !!process.env.CI,
  retries: 0,
  reporter: [['list'], ['json', { outputFile: 'test-results/e2e.json' }]],
  use: { baseURL: `http://localhost:${PORT}`, trace: 'off' },
  projects: [
    { name: 'desktop', use: { ...devices['Desktop Chrome'] } },
    { name: 'phone', use: { ...devices['Pixel 7'] } },
    ...(process.env.PW_WEBKIT ? [{ name: 'phone-webkit', use: { ...devices['iPhone 13'] } }] : []),
  ],
  webServer: {
    command: `bash scripts/e2e-server.sh ${PORT}`,
    url: `http://localhost:${PORT}`,
    reuseExistingServer: false,
    timeout: 240_000,
  },
})
