import { Forbidden, ValidationError } from 'payload'
import type { CollectionAfterErrorHook, CollectionBeforeOperationHook } from 'payload'
import { DUPLICATE_EMAIL_ERROR, SIGN_IN_ERROR, validateEmail, validatePassword } from '../lib/credentials'

export const usersBeforeOperation: CollectionBeforeOperationHook<'users'> = async ({ args, operation, req }) => {
  if (operation === 'forgotPassword' || operation === 'resetPassword') {
    throw new Forbidden(req.t)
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
