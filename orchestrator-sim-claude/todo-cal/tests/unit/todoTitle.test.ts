import { describe, expect, test } from 'vitest'

import { normalizeTodoTitle, TODO_TITLE_MAX, validateTodoTitle } from '@/lib/todoTitle'

describe('todo title rule', () => {
  test('AC6: empty title is rejected with "Title is required"', () => {
    expect(validateTodoTitle('')).toBe('Title is required')
  })

  test('AC6: whitespace-only title (spaces/tabs) is rejected', () => {
    expect(validateTodoTitle('   ')).toBe('Title is required')
    expect(validateTodoTitle(' \t \t')).toBe('Title is required')
    expect(validateTodoTitle('\n')).toBe('Title is required')
  })

  test('AC6: non-string title is rejected', () => {
    expect(validateTodoTitle(undefined)).toBe('Title is required')
    expect(validateTodoTitle(null)).toBe('Title is required')
    expect(validateTodoTitle(42)).toBe('Title is required')
    expect(validateTodoTitle({})).toBe('Title is required')
  })

  test('AC1: TODO_TITLE_MAX is 200', () => {
    expect(TODO_TITLE_MAX).toBe(200)
  })

  test('AC1: title of exactly 200 characters after trimming is accepted', () => {
    expect(validateTodoTitle('a'.repeat(200))).toBe(true)
  })

  test('AC1: title of 201 characters is rejected with "Title must be 200 characters max"', () => {
    expect(validateTodoTitle('a'.repeat(201))).toBe('Title must be 200 characters max')
  })

  test('AC1: surrounding whitespace is trimmed before the length check', () => {
    expect(validateTodoTitle(`  \t${'a'.repeat(200)}\t  `)).toBe(true)
    expect(validateTodoTitle(`  ${'a'.repeat(201)}  `)).toBe('Title must be 200 characters max')
  })

  test('AC1: a normal title is accepted', () => {
    expect(validateTodoTitle('Buy milk')).toBe(true)
  })

  test("AC3: normalizeTodoTitle trims strings and returns '' for non-strings", () => {
    expect(normalizeTodoTitle('  Trim me  ')).toBe('Trim me')
    expect(normalizeTodoTitle('\tx\n')).toBe('x')
    expect(normalizeTodoTitle(undefined)).toBe('')
    expect(normalizeTodoTitle(null)).toBe('')
    expect(normalizeTodoTitle(5)).toBe('')
  })
})
