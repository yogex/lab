import { defineConfig, devices } from '@playwright/test'

const port = Number(process.env.E2E_PORT ?? 3390)
const baseURL = `http://127.0.0.1:${port}`
const projects = [
  { name: 'desktop', use: { ...devices['Desktop Chrome'] } },
  { name: 'phone', use: { ...devices['iPhone 13'], defaultBrowserType: 'chromium' as const } },
]
if (process.env.SIM_WEBKIT === '1') {
  projects.push({ name: 'phone-webkit', use: { ...devices['iPhone 13'], defaultBrowserType: 'webkit' } })
}

export default defineConfig({
  testDir: 'tests/e2e',
  fullyParallel: false,
  workers: 1,
  retries: 0,
  timeout: 25_000,
  use: { baseURL },
  projects,
  webServer: {
    command: `npm run start -- --hostname 127.0.0.1 --port ${port}`,
    url: baseURL,
    timeout: 40_000,
    reuseExistingServer: false,
  },
})
