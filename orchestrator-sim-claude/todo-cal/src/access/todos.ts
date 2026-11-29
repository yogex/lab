import type { Access } from 'payload'

// `todos` access (research.md R6, data-model.md "Todo" › Access). The `Where`
// result is ANDed into every list, by-id and bulk query, so a user only ever
// reaches their own todos; `owner equals <id>` never matches an ownerless row.

/** Creating a todo needs a signed-in user. */
export const signedIn: Access = ({ req }) => Boolean(req.user)

/** Read / update / delete: only the owner's todos. */
export const ownTodos: Access = ({ req }) => (req.user ? { owner: { equals: req.user.id } } : false)
