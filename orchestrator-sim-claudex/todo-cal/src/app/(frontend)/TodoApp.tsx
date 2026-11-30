'use client'

import { useEffect, useRef, useState, type FormEvent } from 'react'
import { validateTitle } from '@/lib/todoTitle'
import type { Todo } from '@/payload-types'

const addError = 'Could not add the todo. Try again.'

export function TodoApp({ initialTodos }: { initialTodos: Todo[] }) {
  const [todos, setTodos] = useState(initialTodos)
  const [title, setTitle] = useState('')
  const [titleError, setTitleError] = useState('')
  const [actionError, setActionError] = useState('')
  const [pending, setPending] = useState(false)
  const addInFlight = useRef(false)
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
          {todos.map((todo) => (
            <li key={todo.id}>
              <span>{todo.title}</span>
            </li>
          ))}
        </ul>
      ) : (
        <p className="empty-todos">No todos yet. Add your first one above.</p>
      )}
    </div>
  )
}
