import { expect, type APIRequestContext } from '@playwright/test'

import type { Todo } from '../../../src/payload-types'

/** Delete every todo so each test starts from an empty list (research.md R8). */
export async function clearTodos(request: APIRequestContext): Promise<void> {
  const res = await request.delete('/api/todos?where[id][exists]=true')
  expect(res.ok(), `clearTodos failed: ${res.status()}`).toBeTruthy()
}

/**
 * Create a todo through the REST API and return the created doc. `extra` can set
 * a `dueDate` and/or `completed` (F2 seeding); omit it for an F1-style todo.
 */
export async function createTodo(
  request: APIRequestContext,
  title: string,
  extra: { dueDate?: string | null; completed?: boolean } = {},
): Promise<Todo> {
  const res = await request.post('/api/todos', { data: { title, ...extra } })
  expect(res.status(), `createTodo failed for "${title}"`).toBe(201)
  let doc = ((await res.json()) as { doc: Todo }).doc
  if (extra.completed !== undefined && Boolean(doc.completed) !== extra.completed) {
    const patch = await request.patch(`/api/todos/${doc.id}`, { data: { completed: extra.completed } })
    expect(patch.ok(), `createTodo could not set completed for "${title}"`).toBeTruthy()
    doc = ((await patch.json()) as { doc: Todo }).doc
  }
  return doc
}

/** List todos through the REST API (newest first). */
export async function listTodos(
  request: APIRequestContext,
): Promise<{ docs: Todo[]; totalDocs: number }> {
  const res = await request.get('/api/todos?sort=-createdAt,-id&limit=0')
  expect(res.ok()).toBeTruthy()
  return (await res.json()) as { docs: Todo[]; totalDocs: number }
}
