import { useState, type FormEvent } from 'react'
import { ApiError } from '../api/client'
import { Field } from '../components/Field'
import { useAuth } from './context'
import { t } from '../lib/i18n'
import { isEmail } from '../lib/email'

function explain(e: unknown): string {
  if (!(e instanceof ApiError)) return t('Something went wrong. Try again.')
  const wait = t('Try again in {n} min.', { n: e.retryAfterMinutes })
  switch (e.code) {
    case 'ACCOUNT_LOCKED_OUT':
      return `${t('Too many wrong passwords. The account is locked.')} ${wait}`
    case 'RATE_LIMITED':
      return `${t('Too many sign-in attempts from this network.')} ${wait}`
    case 'ACCOUNT_DEACTIVATED':
      return t('This account has been deactivated. Contact your administrator.')
    default:
      return t(e.message)
  }
}

export function SignInForm({ fixedEmail }: { fixedEmail?: string }) {
  const { signIn } = useAuth()
  const [email, setEmail] = useState(fixedEmail ?? '')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  async function submit(e: FormEvent) {
    e.preventDefault()
    if (busy) return
    if (!email.trim() || !password) {
      setError(t('Enter your email and password.'))
      return
    }
    if (!isEmail(email)) {
      setError(t('Enter a valid email address.'))
      return
    }
    setBusy(true)
    setError(null)
    try {
      await signIn(email, password)
    } catch (err) {
      setError(explain(err))
      setPassword('')
      setBusy(false)
    }
  }

  return (
    <form onSubmit={submit} noValidate className="stack">
      <Field label={t('Email')}>
        {(p) => (
          <input
            {...p}
            type="email"
            autoComplete="username"
            autoCapitalize="none"
            spellCheck={false}
            value={email}
            readOnly={!!fixedEmail}
            onChange={(e) => setEmail(e.target.value)}
          />
        )}
      </Field>
      <Field label={t('Password')}>
        {(p) => (
          <input
            {...p}
            type="password"
            autoComplete="current-password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        )}
      </Field>
      {error && (
        <p className="error" role="alert">
          {error}
        </p>
      )}
      <button className="btn" disabled={busy}>
        {busy ? t('Signing in…') : t('Sign in')}
      </button>
    </form>
  )
}
