import * as migration_20261129_205655_g1_rerun from './20261129_205655_g1_rerun';
import * as migration_20261129_211437_f1_todos from './20261129_211437_f1_todos';

export const migrations = [
  {
    up: migration_20261129_205655_g1_rerun.up,
    down: migration_20261129_205655_g1_rerun.down,
    name: '20261129_205655_g1_rerun',
  },
  {
    up: migration_20261129_211437_f1_todos.up,
    down: migration_20261129_211437_f1_todos.down,
    name: '20261129_211437_f1_todos'
  },
];
