import { expect, type APIRequestContext } from '@playwright/test'

import type { Todo } from '../../../src/payload-types'

/** Delete every todo so each test starts from an empty list (research.md R8). */
export async function clearTodos(request: APIRequestContext): Promise<void> {
  const res = await request.delete('/api/todos?where[id][exists]=true')
  expect(res.ok(), `clearTodos failed: ${res.status()}`).toBeTruthy()
}

/** Create a todo through the REST API and return the created doc. */
export async function createTodo(request: APIRequestContext, title: string): Promise<Todo> {
  const res = await request.post('/api/todos', { data: { title } })
  expect(res.status(), `createTodo failed for "${title}"`).toBe(201)
  const json = (await res.json()) as { doc: Todo }
  return json.doc
}

/** List todos through the REST API (newest first). */
export async function listTodos(
  request: APIRequestContext,
): Promise<{ docs: Todo[]; totalDocs: number }> {
  const res = await request.get('/api/todos?sort=-createdAt,-id&limit=0')
  expect(res.ok()).toBeTruthy()
  return (await res.json()) as { docs: Todo[]; totalDocs: number }
}
