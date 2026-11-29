'use client'

import React, { useEffect, useRef, useState } from 'react'

import { SESSION_EXPIRED } from '@/lib/authMessages'
import { DUE_DATE_MESSAGE, normalizeDueDate, validateDueDate } from '@/lib/dueDate'
import { normalizeTodoTitle, validateTodoTitle } from '@/lib/todoTitle'
import type { Todo } from '@/payload-types'

type Props = { initialTodos: Todo[] }

const SAVE_FAILED = 'Could not save. Please try again.'

/** 401/403: the session is gone (expired or signed out elsewhere), F4 research.md R10. */
function isSessionEnded(res: Response): boolean {
  return res.status === 401 || res.status === 403
}

type ErrorBody = { errors?: { data?: { errors?: { message?: string }[] } }[] }

/** First field message from a Payload 400 response, if there is one. */
async function firstFieldMessage(res: Response): Promise<string | undefined> {
  try {
    const body = (await res.json()) as ErrorBody
    return body.errors?.flatMap((e) => e.data?.errors ?? []).find((e) => e.message)?.message
  } catch {
    return undefined
  }
}

export function TodoList({ initialTodos }: Props) {
  const [todos, setTodos] = useState<Todo[]>(initialTodos)
  const [title, setTitle] = useState('')
  // `YYYY-MM-DD` from <input type="date">, or '' for no due date.
  const [dueDate, setDueDate] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [creating, setCreating] = useState(false)
  // Guards against a second submit before the disabled state has rendered.
  const creatingRef = useRef(false)
  const inputRef = useRef<HTMLInputElement>(null)
  // Ids of todos with a toggle or delete request in flight.
  const [pending, setPending] = useState<ReadonlySet<number>>(new Set())
  const pendingRef = useRef(new Set<number>())
  // Set after a successful add; focus is restored once the input is enabled again.
  const refocusRef = useRef(false)

  useEffect(() => {
    if (!creating && refocusRef.current) {
      refocusRef.current = false
      inputRef.current?.focus()
    }
  }, [creating])

  async function handleAdd(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (creatingRef.current) return

    const valid = validateTodoTitle(title)
    if (valid !== true) {
      setError(valid)
      return
    }
    if (validateDueDate(dueDate) !== true) {
      setError(DUE_DATE_MESSAGE)
      return
    }

    creatingRef.current = true
    setCreating(true)
    try {
      const res = await fetch('/api/todos', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ title: normalizeTodoTitle(title), dueDate: normalizeDueDate(dueDate) }),
      })
      if (res.ok) {
        const json = (await res.json()) as { doc: Todo }
        setTodos((current) => [json.doc, ...current])
        setError(null)
        setTitle('')
        setDueDate('')
        refocusRef.current = true
      } else if (isSessionEnded(res)) {
        setError(SESSION_EXPIRED)
      } else if (res.status === 400) {
        setError((await firstFieldMessage(res)) ?? SAVE_FAILED)
      } else {
        setError(SAVE_FAILED)
      }
    } catch {
      setError(SAVE_FAILED)
    } finally {
      creatingRef.current = false
      setCreating(false)
    }
  }

  function setItemPending(id: number, isPending: boolean) {
    if (isPending) pendingRef.current.add(id)
    else pendingRef.current.delete(id)
    setPending(new Set(pendingRef.current))
  }

  async function handleToggle(todo: Todo) {
    if (pendingRef.current.has(todo.id)) return
    setItemPending(todo.id, true)
    try {
      const res = await fetch(`/api/todos/${todo.id}`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ completed: !todo.completed }),
      })
      if (isSessionEnded(res)) {
        setError(SESSION_EXPIRED)
        return
      }
      if (!res.ok) throw new Error(`PATCH failed: ${res.status}`)
      const json = (await res.json()) as { doc: Todo }
      setTodos((current) => current.map((t) => (t.id === todo.id ? json.doc : t)))
      setError(null)
    } catch {
      setError(SAVE_FAILED)
    } finally {
      setItemPending(todo.id, false)
    }
  }

  async function handleDelete(todo: Todo) {
    if (pendingRef.current.has(todo.id)) return
    setItemPending(todo.id, true)
    try {
      const res = await fetch(`/api/todos/${todo.id}`, { method: 'DELETE' })
      if (isSessionEnded(res)) {
        setError(SESSION_EXPIRED)
        return
      }
      if (!res.ok) throw new Error(`DELETE failed: ${res.status}`)
      setTodos((current) => current.filter((t) => t.id !== todo.id))
      setError(null)
    } catch {
      setError(SAVE_FAILED)
    } finally {
      setItemPending(todo.id, false)
    }
  }

  return (
    <section className="todos">
      <form aria-label="Add todo" className="todo-form" onSubmit={handleAdd} noValidate>
        <label htmlFor="new-todo" className="todo-form-label">
          New todo
        </label>
        <div className="todo-form-row">
          <input
            id="new-todo"
            ref={inputRef}
            type="text"
            className="todo-input"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            disabled={creating}
            autoComplete="off"
          />
          <span className="todo-due-field">
            <label htmlFor="new-todo-due" className="todo-due-label">
              Due date (optional)
            </label>
            <input
              id="new-todo-due"
              type="date"
              className="todo-due-input"
              value={dueDate}
              onChange={(e) => setDueDate(e.target.value)}
              disabled={creating}
            />
          </span>
          <button type="submit" className="todo-add" disabled={creating}>
            Add
          </button>
        </div>
      </form>
      {error ? (
        <p role="alert" className="todo-alert">
          {error}
          {error === SESSION_EXPIRED ? (
            <>
              {' '}
              <a href="/sign-in?next=/">Sign in</a>
            </>
          ) : null}
        </p>
      ) : null}
      {todos.length === 0 ? <p className="todos-empty">No todos yet.</p> : null}
      <ul aria-label="Todos" className="todo-list">
        {todos.map((todo) => (
          <li
            key={todo.id}
            className="todo-item"
            data-completed={todo.completed ? '' : undefined}
          >
            <label className="todo-check">
              <input
                type="checkbox"
                aria-label={`Mark "${todo.title}" complete`}
                checked={!!todo.completed}
                disabled={pending.has(todo.id)}
                onChange={() => handleToggle(todo)}
              />
            </label>
            <span className="todo-text">
              <span className="todo-title">{todo.title}</span>
              {todo.dueDate ? (
                <time className="todo-due" dateTime={todo.dueDate}>
                  {todo.dueDate}
                </time>
              ) : null}
            </span>
            <button
              type="button"
              className="todo-delete"
              aria-label={`Delete "${todo.title}"`}
              disabled={pending.has(todo.id)}
              onClick={() => handleDelete(todo)}
            >
              Delete
            </button>
          </li>
        ))}
      </ul>
    </section>
  )
}
