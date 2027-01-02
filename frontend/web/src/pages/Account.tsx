import { useState, type FormEvent } from 'react'
import { api, ApiError } from '../api/client'
import { useUser } from '../api/queries'
import { session } from '../api/session'
import type { Tokens } from '../api/types'
import { Field } from '../components/Field'
import { usePageTitle } from '../components/states'
import { roleName } from '../lib/roles'
import { Banner } from '../components/Banner'
import { t } from '../lib/i18n'

export function Account() {
  usePageTitle(t('Account'))
  const user = useUser()
  return (
    <div className="narrow">
      <Banner title={t('Account')} lead={user.displayName} />
      <dl className="card facts">
        <dt>{t('Name')}</dt>
        <dd>{user.displayName}</dd>
        <dt>{t('Email')}</dt>
        <dd>{user.email}</dd>
        <dt>{t('Username')}</dt>
        <dd>{user.username}</dd>
        <dt>{t('Role')}</dt>
        <dd>{roleName[user.role]}</dd>
        <dt>{t('Clinic')}</dt>
        <dd>{user.clinic ? `${user.clinic.name}, ${user.clinic.district}` : t('All clinics')}</dd>
      </dl>
      <ChangePassword />
    </div>
  )
}

function ChangePassword() {
  const empty = { current: '', next: '', repeat: '' }
  const [form, setForm] = useState(empty)
  const [errors, setErrors] = useState<Partial<typeof empty>>({})
  const [failure, setFailure] = useState<string | null>(null)
  const [state, setState] = useState<'idle' | 'busy' | 'done'>('idle')

  async function submit(e: FormEvent) {
    e.preventDefault()
    if (state === 'busy') return
    const found: Partial<typeof empty> = {}
    if (!form.current) found.current = t('Enter your current password.')
    if ([...form.next].length < 8) found.next = t('Use at least 8 characters.')
    if (form.repeat !== form.next) found.repeat = t('The two new passwords differ.')
    setErrors(found)
    setFailure(null)
    if (Object.keys(found).length > 0) return setState('idle')
    setState('busy')
    try {
      const { tokens } = await api<{ tokens: Tokens }>('/auth/change-password', {
        method: 'POST',
        body: { currentPassword: form.current, newPassword: form.next },
      })
      session.set(tokens)
      setForm(empty)
      setState('done')
    } catch (err) {
      setState('idle')
      if (err instanceof ApiError && err.code === 'WRONG_CURRENT_PASSWORD') setErrors({ current: t(err.message) })
      else if (err instanceof ApiError && err.code === 'PASSWORD_UNCHANGED') setErrors({ next: t(err.message) })
      else setFailure(t(err instanceof ApiError ? err.message : 'Something went wrong. Try again.'))
    }
  }

  const input = (key: keyof typeof empty, label: string, autoComplete: string, hint?: string) => (
    <Field label={label} hint={hint} error={errors[key]}>
      {(p) => (
        <input
          {...p}
          type="password"
          autoComplete={autoComplete}
          value={form[key]}
          onChange={(e) => setForm((f) => ({ ...f, [key]: e.target.value }))}
        />
      )}
    </Field>
  )

  return (
    <form onSubmit={submit} noValidate className="card stack">
      <h2>{t('Change password')}</h2>
      <p>{t('You stay signed in here and are signed out on every other device.')}</p>
      {input('current', t('Current password'), 'current-password')}
      {input('next', t('New password'), 'new-password', t('At least 8 characters'))}
      {input('repeat', t('New password again'), 'new-password')}
      {failure && (
        <p className="error" role="alert">
          {failure}
        </p>
      )}
      <button className="btn" disabled={state === 'busy'}>
        {state === 'busy' ? t('Changing…') : t('Change password')}
      </button>
      {state === 'done' && <p role="status">{t('Password changed.')}</p>}
    </form>
  )
}
