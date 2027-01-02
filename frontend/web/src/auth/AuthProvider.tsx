import { useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { api, ApiError, apiPublic, setSessionEndHandler } from '../api/client'
import { session } from '../api/session'
import type { Tokens, User } from '../api/types'
import { Dialog } from '../components/Dialog'
import { AuthContext, type Auth } from './context'
import { SignInForm } from './SignInForm'
import { t } from '../lib/i18n'

type State = Pick<Auth, 'status' | 'user' | 'notice'>
const signedOut = (notice: string | null = null): State => ({ status: 'signedOut', user: null, notice })

export function AuthProvider({ children }: { children: ReactNode }) {
  const queries = useQueryClient()
  const [state, setState] = useState<State>(() =>
    session.get() ? { status: 'loading', user: null, notice: null } : signedOut(),
  )
  const [expired, setExpired] = useState<'expired' | 'elsewhere' | null>(null)
  const [attempt, setAttempt] = useState(0)

  const leave = useCallback(
    (notice: string | null = null) => {
      session.clear()
      queries.clear()
      setExpired(null)
      setState(signedOut(notice))
    },
    [queries],
  )

  useEffect(() => {
    setSessionEndHandler((why) => {
      if (why === 'deactivated') leave(t('This account has been deactivated. Contact your administrator.'))
      else setExpired(why)
    })
  }, [leave])

  useEffect(() => {
    if (!session.get()) return
    let stale = false
    api<{ user: User }>('/auth/me').then(
      ({ user }) => !stale && setState({ status: 'signedIn', user, notice: null }),
      (e) => {
        if (stale) return
        if (e instanceof ApiError && (e.status === 401 || e.status === 403))
          leave(
            t(
              e.status === 403 || e.code === 'SIGNED_IN_ELSEWHERE'
                ? e.message
                : 'Your session has ended. Sign in again.',
            ),
          )
        else setState({ status: 'unreachable', user: null, notice: null })
      },
    )
    return () => {
      stale = true
    }
  }, [attempt, leave])

  const signIn = useCallback(
    async (email: string, password: string) => {
      const { user, tokens } = await apiPublic<{ user: User; tokens: Tokens }>('/auth/login', {
        email: email.trim(),
        password,
      })
      session.set(tokens)
      setExpired(null)
      setState({ status: 'signedIn', user, notice: null })
      void queries.invalidateQueries()
    },
    [queries],
  )

  const signOut = useCallback(() => {
    const refreshToken = session.get()?.refreshToken
    leave()
    if (refreshToken) apiPublic('/auth/logout', { refreshToken }).catch(() => {})
  }, [leave])

  const retry = useCallback(() => {
    setState({ status: 'loading', user: null, notice: null })
    setAttempt((n) => n + 1)
  }, [])

  const auth = useMemo<Auth>(() => ({ ...state, signIn, signOut, retry }), [state, signIn, signOut, retry])

  return (
    <AuthContext value={auth}>
      {children}
      {expired && state.user && (
        <Dialog
          title={expired === 'elsewhere' ? t('Signed in on another device') : t('Your session has ended')}
          onClose={null}
        >
          <p>
            {expired === 'elsewhere'
              ? t('An account can be used on one device at a time. Sign in here to continue; the other device is signed out.')
              : t('Sign in again to continue where you left off.')}
          </p>
          <SignInForm fixedEmail={state.user.email} />
          <p>
            <button type="button" className="link" onClick={signOut}>
              {t('Leave and sign in as someone else')}
            </button>
          </p>
        </Dialog>
      )}
    </AuthContext>
  )
}
