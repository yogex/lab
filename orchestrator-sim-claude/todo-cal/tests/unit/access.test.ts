import { describe, expect, test } from 'vitest'

import { ownTodos, signedIn as todosSignedIn } from '@/access/todos'
import { anyone, selfOnly, signedIn as usersSignedIn } from '@/access/users'

// Minimal access args: the functions only look at `req.user`.
type AccessArg = Parameters<typeof ownTodos>[0]
const as = (user: { id: number } | null) => ({ req: { user } }) as unknown as AccessArg

const A = { id: 1 }
const B = { id: 2 }

describe('F4 access control', () => {
  test('AC4: todos create is allowed only with a user', () => {
    expect(todosSignedIn(as(A))).toBe(true)
    expect(todosSignedIn(as(null))).toBe(false)
  })

  test('AC4: todos read, update and delete return { owner: { equals: user.id } } for a user and false when signed out', () => {
    expect(ownTodos(as(A))).toEqual({ owner: { equals: 1 } })
    expect(ownTodos(as(null))).toBe(false)
  })

  test("AC4: users create is open, and users read, update and delete are limited to the user's own id", () => {
    expect(anyone(as(null))).toBe(true)
    expect(selfOnly(as(A))).toEqual({ id: { equals: 1 } })
    expect(selfOnly(as(null))).toBe(false)
  })

  test('AC4: users admin access requires a signed-in user', () => {
    expect(usersSignedIn(as(A))).toBe(true)
    expect(usersSignedIn(as(null))).toBe(false)
  })

  test("AC5: user B's todos constraint never equals user A's id", () => {
    const forB = ownTodos(as(B))
    expect(forB).toEqual({ owner: { equals: 2 } })
    expect(forB).not.toEqual(ownTodos(as(A)))
    expect(JSON.stringify(forB)).not.toContain(`"equals":${A.id}`)
  })
})
