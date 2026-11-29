import * as migration_20261129_032224_init from './20261129_032224_init';
import * as migration_20261129_034046_todos from './20261129_034046_todos';

export const migrations = [
  {
    up: migration_20261129_032224_init.up,
    down: migration_20261129_032224_init.down,
    name: '20261129_032224_init',
  },
  {
    up: migration_20261129_034046_todos.up,
    down: migration_20261129_034046_todos.down,
    name: '20261129_034046_todos'
  },
];
