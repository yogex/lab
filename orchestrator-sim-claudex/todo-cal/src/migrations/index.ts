import * as migration_20261129_234455_initial from './20261129_234455_initial';
import * as migration_20261130_082223_todos from './20261130_082223_todos';
import * as migration_20261130_090052_due_date from './20261130_090052_due_date';
import * as migration_20261130_141502_todo_owner from './20261130_141502_todo_owner';
import * as migration_20261203_011316_matrix_dummy from './20261203_011316_matrix_dummy';

export const migrations = [
  {
    up: migration_20261129_234455_initial.up,
    down: migration_20261129_234455_initial.down,
    name: '20261129_234455_initial',
  },
  {
    up: migration_20261130_082223_todos.up,
    down: migration_20261130_082223_todos.down,
    name: '20261130_082223_todos',
  },
  {
    up: migration_20261130_090052_due_date.up,
    down: migration_20261130_090052_due_date.down,
    name: '20261130_090052_due_date',
  },
  {
    up: migration_20261130_141502_todo_owner.up,
    down: migration_20261130_141502_todo_owner.down,
    name: '20261130_141502_todo_owner',
  },
  {
    up: migration_20261203_011316_matrix_dummy.up,
    down: migration_20261203_011316_matrix_dummy.down,
    name: '20261203_011316_matrix_dummy'
  },
];
