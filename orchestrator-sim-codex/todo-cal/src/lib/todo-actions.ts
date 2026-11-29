'use server'

import config from '@/payload.config'
import type { Todo } from '@/payload-types'
import { getPayload } from 'payload'
import { validateTodoTitle } from './todo-title'

type Change = { todo: Todo } | { error: string }

export async function addTodo(rawTitle: string): Promise<Change> {
  const validation = validateTodoTitle(rawTitle)
  if (!validation.ok) return { error: validation.error }

  try {
    const payload = await getPayload({ config })
    const todo = await payload.create({
      collection: 'todos',
      data: { title: validation.title, completed: false },
    })
    return { todo }
  } catch {
    return { error: 'Could not add the todo. Try again.' }
  }
}

export async function setTodoComplete(id: number, completed: boolean): Promise<Change> {
  if (!Number.isSafeInteger(id) || id < 1 || typeof completed !== 'boolean') {
    return { error: 'That todo could not be updated.' }
  }

  try {
    const payload = await getPayload({ config })
    const todo = await payload.update({ collection: 'todos', id, data: { completed } })
    return { todo }
  } catch {
    return { error: 'Could not update the todo. Try again.' }
  }
}

export async function deleteTodo(id: number): Promise<{ error?: string }> {
  if (!Number.isSafeInteger(id) || id < 1) return { error: 'That todo could not be deleted.' }

  try {
    const payload = await getPayload({ config })
    await payload.delete({ collection: 'todos', id })
    return {}
  } catch {
    return { error: 'Could not delete the todo. Try again.' }
  }
}
