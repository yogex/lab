import crypto from 'node:crypto'
import { promisify } from 'node:util'
import { AuthenticationError, Forbidden, LockedAuth, ValidationError } from 'payload'
import type { CollectionAfterErrorHook, CollectionBeforeOperationHook } from 'payload'
import { DUPLICATE_EMAIL_ERROR, normalizeEmail, SIGN_IN_ERROR, validateEmail, validatePassword } from '../lib/credentials'
import type { User } from '../payload-types'

const dummySalt = '0'.repeat(64)
const dummyHash = Buffer.alloc(32)

export const usersBeforeOperation: CollectionBeforeOperationHook<'users'> = async ({ args, operation, req }) => {
  if (operation === 'forgotPassword' || operation === 'resetPassword') {
    throw new Forbidden(req.t)
  }

  if (operation === 'login') {
    const { email, password } = args.data
    const normalizedEmail = typeof email === 'string' ? normalizeEmail(email) : ''
    if (!normalizedEmail || typeof password !== 'string' || !password.trim()) {
      return args
    }

    const { payload } = req
    const account = await payload.db.findOne<Pick<User, 'id' | 'lockUntil'>>({
      collection: 'users',
      req,
      select: { lockUntil: true },
      where: { email: { equals: normalizedEmail } },
    })
    const locked = account?.lockUntil && Date.parse(account.lockUntil) > Date.now()
    if (!account || locked) {
      // Payload rejects these cases before comparing a password. Match its current hash parameters.
      const candidateHash = await promisify(crypto.pbkdf2)(
        password, dummySalt, payload.config.auth.passwordHashIterations, dummyHash.length, 'sha256',
      )
      crypto.timingSafeEqual(candidateHash, dummyHash)
      throw account ? new LockedAuth(req.t) : new AuthenticationError(req.t)
    }

    return args
  }

  if (operation !== 'create' && operation !== 'update' && operation !== 'updateByID') {
    return args
  }

  const { data } = args
  if (operation === 'create' || Object.hasOwn(data, 'email')) {
    const email = validateEmail(data.email)
    if (!email.ok) {
      throw new ValidationError({ collection: 'users', errors: [{ path: 'email', message: email.error }] })
    }
    data.email = email.value
  }

  if (operation === 'create' || Object.hasOwn(data, 'password')) {
    const password = validatePassword(data.password)
    if (!password.ok) {
      throw new ValidationError({ collection: 'users', errors: [{ path: 'password', message: password.error }] })
    }
  }

  if (operation === 'create') {
    const { totalDocs } = await req.payload.count({
      collection: 'users',
      where: { email: { equals: data.email } },
      overrideAccess: true,
      req,
    })
    if (totalDocs > 0) {
      throw new ValidationError({
        collection: 'users', errors: [{ path: 'email', message: DUPLICATE_EMAIL_ERROR }],
      })
    }
  }

  return args
}

export const usersAfterError: CollectionAfterErrorHook = ({ error }) => {
  if (error.name === 'AuthenticationError' || error.name === 'LockedAuth') {
    return { status: 401, response: { errors: [{ message: SIGN_IN_ERROR }] } }
  }

  if (error.name === 'ValidationError') {
    const validation = error as ValidationError
    const errors = validation.data?.errors.filter(({ path }) => path === 'email' || path === 'password')
    if (errors?.length) {
      return { response: { errors: [{ name: validation.name, message: validation.message, data: { errors } }] } }
    }
  }
}
