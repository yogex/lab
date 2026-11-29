'use client'

import { type FormEvent, useState, useTransition } from 'react'
import type { Todo } from '@/payload-types'
import { addTodo, deleteTodo, setTodoComplete } from '@/lib/todo-actions'
import { validateTodoTitle } from '@/lib/todo-title'

export function TodoList({ initialTodos }: { initialTodos: Todo[] }) {
  const [todos, setTodos] = useState(initialTodos)
  const [title, setTitle] = useState('')
  const [error, setError] = useState('')
  const [pending, startTransition] = useTransition()

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    const validation = validateTodoTitle(title)
    if (!validation.ok) {
      setError(validation.error)
      return
    }

    setError('')
    startTransition(async () => {
      const result = await addTodo(validation.title)
      if ('error' in result) {
        setError(result.error)
      } else {
        setTodos((current) => [result.todo, ...current])
        setTitle('')
      }
    })
  }

  function complete(todo: Todo, completed: boolean) {
    setError('')
    startTransition(async () => {
      const result = await setTodoComplete(todo.id, completed)
      if ('error' in result) {
        setError(result.error)
      } else {
        setTodos((current) => current.map((item) => item.id === todo.id ? result.todo : item))
      }
    })
  }

  function remove(todo: Todo) {
    setError('')
    startTransition(async () => {
      const result = await deleteTodo(todo.id)
      if (result.error) {
        setError(result.error)
      } else {
        setTodos((current) => current.filter((item) => item.id !== todo.id))
      }
    })
  }

  return (
    <section aria-label="Todos">
      <form onSubmit={submit}>
        <label htmlFor="todo-title">New todo</label>
        <div className="composer">
          <input id="todo-title" value={title} onChange={(event) => setTitle(event.target.value)}
            placeholder="What needs doing?" aria-describedby={error ? 'todo-error' : undefined}
            readOnly={pending} />
          <button type="submit" disabled={pending}>Add</button>
        </div>
      </form>
      {error && <p role="alert" id="todo-error">{error}</p>}
      {todos.length === 0 ? (
        <p className="empty">No todos yet.</p>
      ) : (
        <ul className="todos">
          {todos.map((todo) => (
            <li key={todo.id}>
              <label className="todo-label">
                <input type="checkbox" checked={todo.completed === true} disabled={pending}
                  onChange={(event) => complete(todo, event.target.checked)} />
                <span className={todo.completed ? 'completed' : undefined}>{todo.title}</span>
              </label>
              <button type="button" className="delete" aria-label={`Delete ${todo.title}`}
                disabled={pending} onClick={() => remove(todo)}>Delete</button>
            </li>
          ))}
        </ul>
      )}
    </section>
  )
}
