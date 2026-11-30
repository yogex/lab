import { describe, expect, it } from 'vitest'
import { validateDueDate } from '@/lib/dueDate'

describe('due dates', () => {
  it.each(['2026-12-05', '2028-02-29', '1900-01-01'])('preserves the day %s', (value) => {
    expect(validateDueDate(value)).toEqual({ ok: true, value })
  })

  it.each([undefined, null, ''].map((value) => ({ value })))(
    'treats $value as absent',
    ({ value }) => {
      expect(validateDueDate(value)).toEqual({ ok: true, value: null })
    },
  )

  it.each([
    '2025-02-29', '2026-02-30', '2026-13-01', '2026-00-10', '26-1-1',
    '2026-12-05T10:00', '2026-12-05\n', '  ', 'abc', 20261205, {},
  ].map((value) => ({ value })))('rejects $value', ({ value }) => {
    expect(validateDueDate(value)).toEqual({ ok: false, error: 'Due date must be a valid date.' })
  })
})
