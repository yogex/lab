import { describe, expect, test } from 'vitest'

import { ownTodosFindArgs, relationId, resolveOwner } from '@/lib/owner'

describe('F4 todo owner', () => {
  test('AC3: relationId returns the id from a number, a string id or a populated { id } object, and null for empty', () => {
    expect(relationId(7)).toBe(7)
    expect(relationId('7')).toBe('7')
    expect(relationId({ id: 7, email: 'a@example.test' })).toBe(7)
    expect(relationId(null)).toBeNull()
    expect(relationId(undefined)).toBeNull()
    expect(relationId('')).toBeNull()
    expect(relationId({})).toBeNull()
  })

  test('AC3: on create resolveOwner returns the signed-in user id and ignores a client-supplied owner', () => {
    expect(resolveOwner({ operation: 'create', userId: 3, value: 9 })).toBe(3)
    expect(resolveOwner({ operation: 'create', userId: 3 })).toBe(3)
  })

  test('AC3: on create without a user resolveOwner returns undefined', () => {
    expect(resolveOwner({ operation: 'create', userId: undefined, value: 9 })).toBeUndefined()
  })

  test('AC3: on update resolveOwner keeps the original owner and ignores a client-supplied owner', () => {
    expect(resolveOwner({ operation: 'update', userId: 3, originalOwner: 3, value: 9 })).toBe(3)
    expect(resolveOwner({ operation: 'update', userId: 3, originalOwner: { id: 3 }, value: 9 })).toBe(3)
    // Even another signed-in user (e.g. through /admin) cannot take it over.
    expect(resolveOwner({ operation: 'update', userId: 9, originalOwner: 3, value: 9 })).toBe(3)
  })

  test('AC3: on update of an ownerless todo resolveOwner keeps it ownerless', () => {
    expect(resolveOwner({ operation: 'update', userId: 3, originalOwner: null, value: 3 })).toBeNull()
    expect(resolveOwner({ operation: 'update', userId: 3, originalOwner: undefined })).toBeNull()
  })

  test('AC6: list and calendar queries pass the requesting user and overrideAccess: false', () => {
    const user = { id: 5 }
    expect(ownTodosFindArgs(user)).toEqual({ collection: 'todos', user, overrideAccess: false })
  })
})
