'use client'

import { useEffect, useRef, useState, type FormEvent } from 'react'
import { validateTitle } from '@/lib/todoTitle'
import type { Todo } from '@/payload-types'

const addError = 'Could not add the todo. Try again.'

interface ValidationResponse {
  errors?: {
    data?: { errors?: { message?: unknown }[] }
  }[]
}

export function TodoApp({ initialTodos }: { initialTodos: Todo[] }) {
  const [todos, setTodos] = useState(initialTodos)
  const [title, setTitle] = useState('')
  const [titleError, setTitleError] = useState('')
  const [actionError, setActionError] = useState('')
  const [pending, setPending] = useState(false)
  const addInFlight = useRef(false)
  const [pendingItems, setPendingItems] = useState<Set<number>>(new Set())
  const itemRequests = useRef(new Set<number>())
  const root = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (root.current) root.current.dataset.hydrated = 'true'
  }, [])

  async function addTodo(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (addInFlight.current) return

    const result = validateTitle(title)
    setActionError('')
    if (!result.ok) {
      setTitleError(result.error)
      return
    }

    setTitleError('')
    addInFlight.current = true
    setPending(true)
    try {
      const response = await fetch('/api/todos', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ title: result.value }),
      })
      if (response.status === 400) {
        const failure: ValidationResponse | null = await response.json().catch(() => null)
        const message = failure?.errors?.[0]?.data?.errors?.[0]?.message
        setTitleError(typeof message === 'string' && message.trim() ? message : addError)
        return
      }
      if (!response.ok) {
        setActionError(addError)
        return
      }
      const { doc }: { doc: Todo } = await response.json()
      setTodos((current) => [doc, ...current])
      setTitle((current) => (current === title ? '' : current))
    } catch {
      setActionError(addError)
    } finally {
      addInFlight.current = false
      setPending(false)
    }
  }

  async function changeTodo(todo: Todo, action: 'toggle' | 'delete') {
    if (itemRequests.current.has(todo.id)) return
    itemRequests.current.add(todo.id)
    setPendingItems(new Set(itemRequests.current))

    const isToggle = action === 'toggle'
    const error = isToggle ? 'Could not update the todo.' : 'Could not delete the todo.'
    try {
      const response = await fetch(
        `/api/todos/${todo.id}`,
        isToggle
          ? {
              method: 'PATCH',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ completed: !todo.completed }),
            }
          : { method: 'DELETE' },
      )
      if (!response.ok) {
        setActionError(error)
        return
      }

      if (isToggle) {
        const { doc }: { doc: Todo } = await response.json()
        setTodos((current) => current.map((item) => (item.id === todo.id ? doc : item)))
      } else {
        setTodos((current) => current.filter((item) => item.id !== todo.id))
      }
      setActionError('')
    } catch {
      setActionError(error)
    } finally {
      itemRequests.current.delete(todo.id)
      setPendingItems(new Set(itemRequests.current))
    }
  }

  return (
    <div ref={root}>
      <form onSubmit={addTodo}>
        <label htmlFor="todo-title">Title</label>
        <div className="add-todo">
          <input
            id="todo-title"
            type="text"
            value={title}
            onChange={(event) => setTitle(event.target.value)}
            aria-invalid={Boolean(titleError)}
            aria-describedby={titleError ? 'todo-title-error' : undefined}
          />
          <button type="submit" disabled={pending}>
            Add
          </button>
        </div>
        {titleError && (
          <p id="todo-title-error" role="alert">
            {titleError}
          </p>
        )}
      </form>
      {actionError && <p role="alert">{actionError}</p>}
      {todos.length ? (
        <ul className="todos" role="list">
          {todos.map((todo) => {
            const completed = Boolean(todo.completed)
            const busy = pendingItems.has(todo.id)

            return (
              <li key={todo.id} data-completed={completed}>
                <label className="todo-check">
                  <input
                    type="checkbox"
                    aria-label={`Complete: ${todo.title}`}
                    checked={completed}
                    disabled={busy}
                    onChange={() => void changeTodo(todo, 'toggle')}
                  />
                  <span className={completed ? 'done' : undefined}>{todo.title}</span>
                </label>
                <button
                  type="button"
                  aria-label={`Delete: ${todo.title}`}
                  disabled={busy}
                  onClick={() => void changeTodo(todo, 'delete')}
                >
                  Delete
                </button>
              </li>
            )
          })}
        </ul>
      ) : (
        <p className="empty-todos">No todos yet. Add your first one above.</p>
      )}
    </div>
  )
}
