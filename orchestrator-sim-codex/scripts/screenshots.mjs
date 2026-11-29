import { mkdir } from 'node:fs/promises'
import { createRequire } from 'node:module'
import path from 'node:path'

const [app, baseURL, output, variant] = process.argv.slice(2)
if (!app || !baseURL || !output || !['baseline', 'f1-candidate'].includes(variant)) {
  throw new Error('Usage: node screenshots.mjs <app-dir> <base-url> <output-dir> baseline|f1-candidate')
}
const require = createRequire(path.join(path.resolve(app), 'package.json'))
const { chromium, devices } = require('playwright')
const { expect } = require('@playwright/test')
await mkdir(output, { recursive: true })

const browser = await chromium.launch({ headless: true, timeout: 15_000 })
try {
  if (variant === 'f1-candidate') {
    const sample = await browser.newPage()
    try {
      await sample.goto(baseURL, { timeout: 15_000 })
      const title = sample.getByRole('textbox', { name: 'New todo' })
      for (const name of ['Return a library book', 'Plan the weekend', 'Water the plants']) {
        await title.fill(name)
        await title.press('Enter')
        await expect(sample.getByText(name, { exact: true })).toBeVisible({ timeout: 8_000 })
      }
      await sample.getByRole('checkbox', { name: 'Return a library book' }).click()
      await expect(sample.getByRole('checkbox', { name: 'Return a library book' })).toBeChecked()
    } finally {
      await sample.close()
    }
  }

  const sizes = [
    ['desktop', { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 }],
    ['phone', { ...devices['iPhone 13'], viewport: { width: 375, height: 812 }, deviceScaleFactor: 1 }],
  ]
  for (const [name, options] of sizes) {
    const context = await browser.newContext(options)
    try {
      const page = await context.newPage()
      await page.goto(baseURL, { timeout: 15_000 })
      await expect(page.getByRole('heading', { name: 'Daylist' })).toBeVisible()
      if (variant === 'f1-candidate') await expect(page.getByRole('listitem')).toHaveCount(3)
      await page.screenshot({ path: path.join(output, `${variant}-${name}.png`), fullPage: true, timeout: 15_000 })
    } finally {
      await context.close()
    }
  }
} finally {
  await browser.close()
}
