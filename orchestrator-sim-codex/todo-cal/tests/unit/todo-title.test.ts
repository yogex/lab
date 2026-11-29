import { describe, expect, it } from 'vitest'
import { validateTodoTitle } from '@/lib/todo-title'

describe('validateTodoTitle', () => {
  it('trims a nonempty title', () => {
    expect(validateTodoTitle('  Plan lunch  ')).toEqual({ ok: true, title: 'Plan lunch' })
  })

  it.each(['', '   ', null])('rejects an empty title (%s)', (value) => {
    expect(validateTodoTitle(value)).toMatchObject({ ok: false })
  })

  it('accepts exactly 200 characters and rejects 201', () => {
    expect(validateTodoTitle('x'.repeat(200))).toMatchObject({ ok: true })
    expect(validateTodoTitle('x'.repeat(201))).toMatchObject({ ok: false })
  })
})
