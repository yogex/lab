import * as migration_20261129_234455_initial from './20261129_234455_initial';
import * as migration_20261130_082223_todos from './20261130_082223_todos';

export const migrations = [
  {
    up: migration_20261129_234455_initial.up,
    down: migration_20261129_234455_initial.down,
    name: '20261129_234455_initial',
  },
  {
    up: migration_20261130_082223_todos.up,
    down: migration_20261130_082223_todos.down,
    name: '20261130_082223_todos'
  },
];
