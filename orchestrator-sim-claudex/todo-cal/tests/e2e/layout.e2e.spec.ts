import { expect, test, type Locator, type Page } from '@playwright/test'
import type { User } from '../../src/payload-types'
import { createAccount, resetAccounts, userA } from '../helpers/accounts'
import { seedTodos } from '../helpers/seedTodos'
import { signIn } from '../helpers/signIn'

async function openPage(page: Page, path: string) {
  await page.goto(path)
  await expect(page.locator('[data-hydrated="true"]')).toBeAttached()
}

async function expectNoHorizontalOverflow(page: Page) {
  const { scrollWidth, innerWidth } = await page.evaluate(() => ({
    scrollWidth: document.documentElement.scrollWidth,
    innerWidth: window.innerWidth,
  }))
  expect(innerWidth).toBe(375)
  expect(scrollWidth).toBeLessThanOrEqual(innerWidth)
}

async function expectTouchTarget(control: Locator) {
  await expect(control).toBeVisible()
  const box = await control.boundingBox()
  expect(box?.width).toBeGreaterThanOrEqual(44)
  expect(box?.height).toBeGreaterThanOrEqual(44)
}

function headerLinks(page: Page) {
  const header = page.getByRole('navigation', { name: 'Main' })
  return [
    header.getByRole('link', { name: 'Todos', exact: true }),
    header.getByRole('link', { name: 'Calendar', exact: true }),
  ]
}

test.describe('375px phone layout', { tag: '@phone' }, () => {
  test.use({ viewport: { width: 375, height: 800 } })

  let owner: User

  test.beforeEach(async ({ page }) => {
    await resetAccounts()
    owner = await createAccount(userA)
    await signIn(page, userA)
    await page.clock.setFixedTime(new Date(2026, 11, 15, 12))
  })

  test('list page has no horizontal overflow at 375px', async ({ page }) => {
    await seedTodos(owner, [
      { title: 'x'.repeat(80) },
      { title: 'Pay rent', dueDate: '2026-12-05' },
      ...Array.from({ length: 6 }, (_, index) => ({ title: 'Todo ' + (index + 1) })),
    ])
    await openPage(page, '/')
    await expect(page.getByRole('listitem')).toHaveCount(8)
    await expectNoHorizontalOverflow(page)
  })

  test('calendar has no horizontal overflow at 375px', async ({ page }) => {
    await seedTodos(owner, ['x'.repeat(80), 'First', 'Second', 'Third', 'Fourth', 'Fifth']
      .map((title) => ({ title, dueDate: '2026-12-12' })))
    await openPage(page, '/calendar?month=2026-12')
    await expectNoHorizontalOverflow(page)

    await page.getByRole('button', { name: '12 December 2026, 6 todos', exact: true }).tap()
    await expect(page.getByRole('region', { name: 'Todos for 12 December 2026' })).toBeVisible()
    await expectNoHorizontalOverflow(page)

    await page.getByRole('link', { name: 'Next month', exact: true }).tap()
    await expect(page.getByRole('heading', { name: 'January 2027', exact: true })).toBeVisible()
    await expectNoHorizontalOverflow(page)
  })

  test('touch targets are at least 44x44 on the list page', async ({ page }) => {
    await seedTodos(owner, [{ title: 'Pay rent' }])
    await openPage(page, '/')
    for (const control of [
      page.getByRole('checkbox', { name: 'Complete: Pay rent' }),
      page.getByRole('button', { name: 'Delete: Pay rent' }),
      page.getByRole('button', { name: 'Add', exact: true }),
      ...headerLinks(page),
    ]) {
      await expectTouchTarget(control)
    }
  })

  test('touch targets are at least 44x44 on the calendar', async ({ page }) => {
    await openPage(page, '/calendar?month=2026-12')
    for (const control of [
      ...headerLinks(page),
      page.getByRole('link', { name: 'Previous month', exact: true }),
      page.getByRole('link', { name: 'Next month', exact: true }),
      page.getByRole('button', { name: 'Today', exact: true }),
    ]) {
      await expectTouchTarget(control)
    }

    const days = await page.getByRole('table').getByRole('button', { name: /^\d+ \w+ 20\d{2},/ }).all()
    expect(days.length).toBeGreaterThanOrEqual(35)
    for (const day of days) {
      await expectTouchTarget(day)
    }
  })
})
