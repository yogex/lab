'use client'

import { useEffect, useRef, useState, type FormEvent } from 'react'
import { validateDueDate } from '@/lib/dueDate'
import { validateTitle } from '@/lib/todoTitle'
import type { Todo } from '@/payload-types'

const addError = 'Could not add the todo. Try again.'

interface ValidationResponse {
  errors?: {
    data?: { errors?: { path?: string; message?: unknown }[] }
  }[]
}

function redirectIfSignedOut(response: Response) {
  if (response.status !== 401 && response.status !== 403) return false

  window.location.assign('/sign-in')
  return true
}

export function TodoApp({ initialTodos }: { initialTodos: Todo[] }) {
  const [todos, setTodos] = useState(initialTodos)
  const [title, setTitle] = useState('')
  const [dueDate, setDueDate] = useState('')
  const [titleError, setTitleError] = useState('')
  const [dueDateError, setDueDateError] = useState('')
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
    const date = validateDueDate(dueDate)
    setActionError('')
    setTitleError(result.ok ? '' : result.error)
    setDueDateError(date.ok ? '' : date.error)
    if (!result.ok || !date.ok) return

    addInFlight.current = true
    setPending(true)
    try {
      const response = await fetch('/api/todos', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          title: result.value,
          ...(date.value ? { dueDate: date.value } : {}),
        }),
      })
      if (redirectIfSignedOut(response)) return
      if (response.status === 400) {
        const failure: ValidationResponse | null = await response.json().catch(() => null)
        const errors = failure?.errors?.flatMap((error) => error.data?.errors ?? []) ?? []
        const dateMessage = errors.find((error) => error.path === 'dueDate')?.message
        const titleMessage = errors.find((error) => error.path === 'title')?.message
        if (typeof dateMessage === 'string' && dateMessage.trim()) {
          setDueDateError(dateMessage)
        }
        if (typeof titleMessage === 'string' && titleMessage.trim()) {
          setTitleError(titleMessage)
        } else if (typeof dateMessage !== 'string' || !dateMessage.trim()) {
          const message = errors[0]?.message
          setTitleError(typeof message === 'string' && message.trim() ? message : addError)
        }
        return
      }
      if (!response.ok) {
        setActionError(addError)
        return
      }
      const { doc }: { doc: Todo } = await response.json()
      setTodos((current) => [doc, ...current])
      setTitle((current) => (current === title ? '' : current))
      setDueDate((current) => (current === dueDate ? '' : current))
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
      if (redirectIfSignedOut(response)) return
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
        <div className="add-todo">
          <div className="todo-field todo-title-field">
            <label htmlFor="todo-title">Title</label>
            <input
              id="todo-title"
              type="text"
              value={title}
              onChange={(event) => setTitle(event.target.value)}
              aria-invalid={Boolean(titleError)}
              aria-describedby={titleError ? 'todo-title-error' : undefined}
            />
          </div>
          <div className="todo-field">
            <label htmlFor="todo-due-date">Due date</label>
            <input
              id="todo-due-date"
              type="date"
              value={dueDate}
              onChange={(event) => setDueDate(event.target.value)}
              aria-invalid={Boolean(dueDateError)}
              aria-describedby={dueDateError ? 'todo-due-date-error' : undefined}
            />
          </div>
          <button type="submit" disabled={pending}>
            Add
          </button>
        </div>
        {titleError && (
          <p id="todo-title-error" role="alert">
            {titleError}
          </p>
        )}
        {dueDateError && (
          <p id="todo-due-date-error" role="alert">
            {dueDateError}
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
                  <span className="todo-details">
                    <span className={completed ? 'todo-title done' : 'todo-title'}>
                      {todo.title}
                    </span>
                    {todo.dueDate && <time dateTime={todo.dueDate}>Due {todo.dueDate}</time>}
                  </span>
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
