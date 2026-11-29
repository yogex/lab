import type { Locator, Page } from '@playwright/test'
import { expect, test } from './fixtures'

import { fixClock, isPhoneWidth } from './helpers/layout'
import { clearTodos } from './helpers/todos'

// F3 (issue #7) AC4: the full journey at desktop and phone size, through the UI only.
// After the first goto('/') the test moves between pages with the header links
// and the calendar day link, never by typing URLs.

const TITLE = 'Journey todo'
const DATE = '2026-11-14'

const mainNav = (page: Page) => page.getByRole('banner').getByRole('navigation', { name: 'Main' })
const listItem = (page: Page) => page.getByRole('list', { name: 'Todos' }).getByRole('listitem')
const cell = (page: Page) => page.locator(`td[data-date="${DATE}"]`)
const panel = (page: Page) => page.getByRole('region', { name: 'Todos on 14 November 2026' })

async function activate(locator: Locator) {
  if (test.info().project.use.hasTouch) await locator.tap()
  else await locator.click()
}

async function addJourneyTodo(page: Page) {
  await page.goto('/')
  await page.getByRole('textbox', { name: 'New todo' }).fill(TITLE)
  await page.getByLabel('Due date (optional)').fill(DATE)
  await activate(page.getByRole('button', { name: 'Add' }))
  await expect(listItem(page).filter({ hasText: TITLE })).toHaveCount(1)
}

async function goCalendar(page: Page) {
  await activate(mainNav(page).getByRole('link', { name: 'Calendar', exact: true }))
  await expect(page).toHaveURL(/\/calendar$/)
  await expect(page.getByRole('heading', { level: 2 })).toHaveText('November 2026')
}

async function selectDay(page: Page) {
  await activate(cell(page).getByRole('link'))
  await expect(page).toHaveURL(/\/calendar\?month=2026-11&day=2026-11-14$/)
  await expect(panel(page)).toBeVisible()
}

const lineThrough = (l: Locator) => l.evaluate((el) => getComputedStyle(el).textDecorationLine)

test.describe('F3 journey', () => {
  test.beforeEach(async ({ page, request }) => {
    await clearTodos(request)
    await fixClock(page)
  })

  test('AC4a: add a todo with a due date and see it in the list and on the calendar', async ({ page }) => {
    await addJourneyTodo(page)
    await expect(listItem(page).filter({ hasText: TITLE }).locator(`time.todo-due[datetime="${DATE}"]`)).toBeVisible()

    await goCalendar(page)
    if (isPhoneWidth(page)) {
      await expect(cell(page).locator('.calendar-count')).toBeVisible()
      await expect(cell(page).locator('.calendar-count')).toHaveText('1')
    } else {
      await expect(cell(page).getByRole('listitem')).toHaveText([TITLE])
      await expect(cell(page).getByRole('listitem')).toBeVisible()
    }
    await selectDay(page)
    await expect(panel(page).getByRole('listitem')).toHaveText([TITLE])
  })

  test('AC4b: complete it and see it struck through in the list and on the calendar', async ({ page }) => {
    await addJourneyTodo(page)
    const checkbox = page.getByRole('checkbox', { name: `Mark "${TITLE}" complete` })
    await activate(checkbox)
    await expect(checkbox).toBeChecked()
    await expect(checkbox).toBeEnabled()
    const item = listItem(page).filter({ hasText: TITLE })
    await expect(item).toHaveAttribute('data-completed', '')
    expect(await lineThrough(item.locator('.todo-title'))).toContain('line-through')

    await goCalendar(page)
    await expect(cell(page).locator('li[data-completed]')).toHaveCount(1)
    if (isPhoneWidth(page)) await expect(cell(page).locator('.calendar-count')).toHaveText('1')
    else expect(await lineThrough(cell(page).getByRole('listitem'))).toContain('line-through')
    await selectDay(page)
    const panelItem = panel(page).getByRole('listitem')
    await expect(panelItem).toHaveText([`${TITLE} (completed)`])
    await expect(panelItem).toHaveAttribute('data-completed', '')
    expect(await lineThrough(panelItem)).toContain('line-through')
  })

  test('AC4c: delete it and see it gone from the list and the calendar', async ({ page }) => {
    await addJourneyTodo(page)
    await activate(page.getByRole('button', { name: `Delete "${TITLE}"` }))
    await expect(listItem(page)).toHaveCount(0)
    await expect(page.getByText('No todos yet.')).toBeVisible()

    await goCalendar(page)
    await expect(cell(page).getByRole('listitem')).toHaveCount(0)
    await expect(cell(page).locator('.calendar-count')).toHaveCount(0)
    await expect(page.getByText(TITLE)).toHaveCount(0)
    await selectDay(page)
    await expect(panel(page)).toContainText('No todos on this day.')
    await expect(panel(page).getByRole('listitem')).toHaveCount(0)
  })
})
