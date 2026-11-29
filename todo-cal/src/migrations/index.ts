import * as migration_20261129_032224_init from './20261129_032224_init';

export const migrations = [
  {
    up: migration_20261129_032224_init.up,
    down: migration_20261129_032224_init.down,
    name: '20261129_032224_init'
  },
];
