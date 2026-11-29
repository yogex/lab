'use client'

import React, { useState } from 'react'

import type { Todo } from '@/payload-types'

type Props = { initialTodos: Todo[] }

export function TodoList({ initialTodos }: Props) {
  const [todos] = useState<Todo[]>(initialTodos)

  return (
    <section className="todos">
      {todos.length === 0 ? <p className="todos-empty">No todos yet.</p> : null}
      <ul aria-label="Todos" className="todo-list">
        {todos.map((todo) => (
          <li key={todo.id} className="todo-item">
            <span className="todo-title">{todo.title}</span>
          </li>
        ))}
      </ul>
    </section>
  )
}
