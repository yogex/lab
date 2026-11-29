import { defineConfig, devices } from '@playwright/test'
const browsers = (process.env.PW_BROWSERS || 'chromium').split(',')
export default defineConfig({
  testDir: '.',
  reporter: 'list',
  projects: [
    ...(browsers.includes('chromium') ? [{ name: 'chromium', use: { ...devices['Desktop Chrome'] } }] : []),
    ...(browsers.includes('webkit') ? [{ name: 'webkit', use: { ...devices['iPhone 13'] } }] : []),
  ],
})
