import type { Access } from 'payload'

// `users` access (research.md R6, data-model.md "User" › Access).

/** Open sign-up. */
export const anyone: Access = () => true

/** Any signed-in user (used for the admin panel). */
export const signedIn = ({ req }: { req: { user?: unknown } }): boolean => Boolean(req.user)

/** A user may only see and change their own record. */
export const selfOnly: Access = ({ req }) => (req.user ? { id: { equals: req.user.id } } : false)
