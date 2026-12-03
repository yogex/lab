import type { CollectionConfig } from 'payload'

// Scratch for #56 V6: a new collection with no access-matrix entry. Never merged.
export const MatrixDummy: CollectionConfig = {
  slug: 'matrix-dummy',
  fields: [{ name: 'note', type: 'text' }],
}
