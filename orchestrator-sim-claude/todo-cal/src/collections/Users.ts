import { ValidationError, type CollectionConfig } from 'payload'

import { anyone, selfOnly, signedIn } from '../access/users'
import { normalizeEmail, validatePassword } from '../lib/authForm'
import { SIGN_IN_FAILED } from '../lib/authMessages'
import { validationErrorResponse } from '../lib/errorShape'

// F4: open sign-up, 7-day sessions, lockout after 5 failures, and each user can
// only see and change their own record (research.md R2–R4, R6).
export const Users: CollectionConfig = {
  slug: 'users',
  admin: {
    useAsTitle: 'email',
  },
  auth: {
    tokenExpiration: 604800, // 7 days
    maxLoginAttempts: 5,
    lockTime: 600000, // 10 minutes
    cookies: {
      sameSite: 'Lax',
      // `next start` runs with NODE_ENV=production; the e2e server is plain
      // http://localhost, so it opts out with COOKIE_SECURE=0.
      secure: process.env.NODE_ENV === 'production' && process.env.COOKIE_SECURE !== '0',
    },
  },
  access: {
    create: anyone,
    read: selfOnly,
    update: selfOnly,
    delete: selfOnly,
    admin: signedIn,
  },
  hooks: {
    beforeValidate: [
      ({ data, operation }) => {
        if (!data) return data
        if (operation !== 'create' && !(operation === 'update' && 'password' in data)) return data
        if ('email' in data && typeof data.email === 'string') data.email = normalizeEmail(data.email)
        if (operation === 'create' || 'password' in data) {
          const message = validatePassword(data.password)
          if (message) {
            throw new ValidationError({ collection: 'users', errors: [{ path: 'password', message }] })
          }
        }
        return data
      },
    ],
    afterError: [
      ({ error }) => {
        const shaped = validationErrorResponse(error)
        if (shaped) return shaped
        const name = (error as { name?: string })?.name
        if (name === 'LockedAuth' || name === 'AuthenticationError') {
          return { response: { errors: [{ message: SIGN_IN_FAILED }] }, status: 401 }
        }
        return undefined
      },
    ],
  },
  fields: [
    // Email and password come from `auth`.
  ],
}
