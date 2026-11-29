import { expect, type Locator, type Page } from '@playwright/test'

// F3 layout helpers (specs/003-responsive-layout research.md R9–R11).

/** The page does not scroll sideways. */
export async function expectNoHorizontalScroll(page: Page): Promise<void> {
  const o = await page.evaluate(() => ({
    scrollWidth: document.documentElement.scrollWidth,
    clientWidth: document.documentElement.clientWidth,
  }))
  expect(o.scrollWidth, 'page scrolls horizontally').toBeLessThanOrEqual(o.clientWidth)
}

/** The element's box is at least `min`×`min` CSS pixels. */
export async function expectMinTarget(locator: Locator, min = 44): Promise<void> {
  await expect(locator).toBeVisible()
  const box = await locator.boundingBox()
  expect(box, `${locator} has no box`).not.toBeNull()
  const size = `${locator} is ${box!.width.toFixed(1)}×${box!.height.toFixed(1)}`
  expect(box!.width, size).toBeGreaterThanOrEqual(min)
  expect(box!.height, size).toBeGreaterThanOrEqual(min)
}

/** Phone size = viewport narrower than the 600px breakpoint. */
export function isPhoneWidth(page: Page): boolean {
  return page.viewportSize()!.width < 600
}

export async function setPhone375(page: Page): Promise<void> {
  await page.setViewportSize({ width: 375, height: 812 })
}

/** 2026-11-14 12:00 in the browser's local zone (a Saturday). */
export async function fixClock(page: Page): Promise<void> {
  await page.clock.setFixedTime(new Date(2026, 10, 14, 12))
}
