'use client'

import { useEffect, useState } from 'react'
import { SIGN_OUT_FAILED } from '@/lib/credentials'

export function SignOutButton() {
  const [pending, setPending] = useState(false)
  const [error, setError] = useState('')

  useEffect(() => {
    function refreshRestoredPage(event: PageTransitionEvent) {
      if (event.persisted) window.location.reload()
    }
    window.addEventListener('pageshow', refreshRestoredPage)
    return () => window.removeEventListener('pageshow', refreshRestoredPage)
  }, [])

  async function signOut() {
    setPending(true)
    setError('')
    try {
      await fetch('/api/users/logout', { method: 'POST' })
      window.location.replace('/sign-in')
    } catch {
      setError(SIGN_OUT_FAILED)
      setPending(false)
    }
  }

  return (
    <div>
      <button type="button" disabled={pending} onClick={() => void signOut()}>Sign out</button>
      {error && <p role="alert">{error}</p>}
    </div>
  )
}
