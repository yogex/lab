import * as migration_20261129_032224_init from './20261129_032224_init';
import * as migration_20261129_034046_todos from './20261129_034046_todos';
import * as migration_20261129_040852_due_date from './20261129_040852_due_date';
import * as migration_20261129_092419_todos_owner from './20261129_092419_todos_owner';

export const migrations = [
  {
    up: migration_20261129_032224_init.up,
    down: migration_20261129_032224_init.down,
    name: '20261129_032224_init',
  },
  {
    up: migration_20261129_034046_todos.up,
    down: migration_20261129_034046_todos.down,
    name: '20261129_034046_todos',
  },
  {
    up: migration_20261129_040852_due_date.up,
    down: migration_20261129_040852_due_date.down,
    name: '20261129_040852_due_date',
  },
  {
    up: migration_20261129_092419_todos_owner.up,
    down: migration_20261129_092419_todos_owner.down,
    name: '20261129_092419_todos_owner',
  },
];
