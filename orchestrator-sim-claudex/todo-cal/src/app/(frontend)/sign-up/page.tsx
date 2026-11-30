import { redirect } from 'next/navigation'
import { connection } from 'next/server'
import { getSignedInUser } from '@/lib/session'
import { AuthForm } from '../AuthForm'

export default async function Page() {
  await connection()
  if (await getSignedInUser()) redirect('/')

  return (
    <section className="todo-page auth-page">
      <h1>Sign up</h1>
      <AuthForm mode="sign-up" />
    </section>
  )
}
