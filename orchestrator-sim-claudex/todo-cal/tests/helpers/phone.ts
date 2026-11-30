import { expect, type Page, type TestInfo } from '@playwright/test'

export function isPhone(testInfo: TestInfo): boolean {
  return testInfo.project.name.startsWith('phone')
}

export async function calendarDayContent(page: Page, testInfo: TestInfo, date: string) {
  if (!isPhone(testInfo)) {
    return page.getByRole('cell', { name: new RegExp('^' + date + '\\b') })
  }

  const day = page.getByRole('button', { name: new RegExp('^' + date + ',') })
  await expect(day).toBeVisible()
  await day.tap()
  return page.getByRole('region', { name: 'Todos for ' + date })
}
