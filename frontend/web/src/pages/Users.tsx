import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useState, type FormEvent } from 'react'
import { api, ApiError } from '../api/client'
import { useClinics, useUser, useUsers } from '../api/queries'
import type { Role, User } from '../api/types'
import { Dialog } from '../components/Dialog'
import { Field } from '../components/Field'
import { ErrorNote, Loaded, usePageTitle } from '../components/states'
import { canManage, creatableRoles, roleName } from '../lib/roles'
import { Avatar } from '../components/Avatar'
import { Banner } from '../components/Banner'
import { Icon } from '../components/Icon'
import { isEmail } from '../lib/email'
import { t } from '../lib/i18n'

export function Users() {
  usePageTitle(t('Users'))
  const me = useUser()
  const all = me.role === 'super_admin'
  const [open, setOpen] = useState<'new' | User | null>(null)
  const [search, setSearch] = useState('')
  const [role, setRole] = useState<Role | ''>('')
  const [active, setActive] = useState('')
  return (
    <>
      <Banner title={t('Users')} lead={t('Create accounts, reset passwords and end lost sessions.')}>
        <button type="button" className="btn" onClick={() => setOpen('new')}>
          <Icon name="add" />
          {t('Create user')}
        </button>
      </Banner>
      <Loaded query={useUsers()}>
        {(users) => {
          const text = search.trim().toLocaleLowerCase()
          const rows = users
            .filter(
              (u) =>
                (!role || u.role === role) &&
                (!active || String(u.isActive) === active) &&
                `${u.displayName} ${u.email} ${u.username} ${u.clinic?.name ?? ''}`.toLocaleLowerCase().includes(text),
            )
            .sort((a, b) => a.displayName.localeCompare(b.displayName))
          return (
            <>
              <div className="filters">
                <label>
                  {all ? t('Name or clinic') : t('Name')}
                  <input type="search" value={search} onChange={(e) => setSearch(e.target.value)} />
                </label>
                <label>
                  {t('Role')}
                  <select value={role} onChange={(e) => setRole(e.target.value as Role | '')}>
                    <option value="">{t('All roles')}</option>
                    {(Object.keys(roleName) as Role[]).map((r) => (
                      <option key={r} value={r}>
                        {roleName[r]}
                      </option>
                    ))}
                  </select>
                </label>
                <label>
                  {t('Status')}
                  <select value={active} onChange={(e) => setActive(e.target.value)}>
                    <option value="">{t('All')}</option>
                    <option value="true">{t('Active')}</option>
                    <option value="false">{t('Deactivated')}</option>
                  </select>
                </label>
              </div>
              {rows.length === 0 ? (
                <p className="empty">{t('No user matches these filters.')}</p>
              ) : (
                <div className="card table-card">
                  <table className="list users">
                    <thead>
                      <tr>
                        <th scope="col">{t('Name')}</th>
                        <th scope="col">{t('Role')}</th>
                        {all && <th scope="col">{t('Clinic')}</th>}
                        <th scope="col">{t('Status')}</th>
                        <th scope="col">
                          <span className="sr">{t('Actions')}</span>
                        </th>
                      </tr>
                    </thead>
                    <tbody>
                      {rows.map((u) => (
                        <tr key={u.id} className={u.isActive ? '' : 'off'}>
                          <th scope="row" className="c-main">
                            <div className="person">
                              <Avatar name={u.displayName} />
                              <span>
                                {u.displayName}
                                <span className="sub">{u.username}</span>
                              </span>
                            </div>
                          </th>
                          <td data-label={t('Role')}>{roleName[u.role]}</td>
                          {all && <td data-label={t('Clinic')}>{u.clinic?.name ?? t('All clinics')}</td>}
                          <td data-label={t('Status')}>{u.isActive ? t('Active') : t('Deactivated')}</td>
                          <td className="c-act">
                            {canManage(me, u) ? (
                              <button
                                type="button"
                                className="link"
                                aria-label={t('Manage {name}', { name: u.displayName })}
                                onClick={() => setOpen(u)}
                              >
                                {t('Manage')}
                              </button>
                            ) : u.id === me.id ? (
                              <span className="small">{t('You')}</span>
                            ) : null}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </>
          )
        }}
      </Loaded>
      {open === 'new' && <CreateUser onClose={() => setOpen(null)} />}
      {open && open !== 'new' && <ManageUser user={open} onClose={() => setOpen(null)} />}
    </>
  )
}

function makePassword(): string {
  const letters = 'abcdefghjkmnpqrstuvwxyz23456789'
  const out: string[] = []
  while (out.length < 12) {
    for (const n of crypto.getRandomValues(new Uint8Array(24)))
      if (n < 256 - (256 % letters.length) && out.length < 12) out.push(letters[n % letters.length]!)
  }
  return [0, 4, 8].map((i) => out.slice(i, i + 4).join('')).join('-')
}

function PasswordOnce({ user, password, onClose }: { user: string; password: string; onClose: () => void }) {
  return (
    <>
      <p>
        {t(
          'Give this password to {name} in person or by phone. It is shown only now. Ask them to change it after they sign in; the system does not force it.',
          { name: user },
        )}
      </p>
      <p className="password">{password}</p>
      <div className="actions">
        <button type="button" className="btn" onClick={onClose}>
          {t('Done')}
        </button>
      </div>
    </>
  )
}

function CreateUser({ onClose }: { onClose: () => void }) {
  const me = useUser()
  const queries = useQueryClient()
  const roles = creatableRoles(me.role)
  const clinics = useClinics(me.role === 'super_admin')
  const [form, setForm] = useState({ displayName: '', email: '', username: '', role: roles[0]!, clinicId: '' })
  const [errors, setErrors] = useState<Partial<Record<keyof typeof form, string>>>({})
  const [password] = useState(makePassword)
  const needsClinic = me.role === 'super_admin' && form.role !== 'super_admin'
  const create = useMutation({
    mutationFn: () =>
      api('/admin/users', {
        method: 'POST',
        body: {
          displayName: form.displayName.trim(),
          email: form.email.trim(),
          username: form.username.trim(),
          role: form.role,
          clinicId: needsClinic ? form.clinicId : '',
          password,
        },
      }),
    onSuccess: () => queries.invalidateQueries({ queryKey: ['users'] }),
    onError: (e) => {
      if (!(e instanceof ApiError)) return
      if (e.code === 'USERNAME_TAKEN') setErrors({ username: t(e.message) })
      if (e.code === 'EMAIL_TAKEN') setErrors({ email: t(e.message) })
    },
  })
  const set = (change: Partial<typeof form>) => setForm((f) => ({ ...f, ...change }))

  function submit(e: FormEvent) {
    e.preventDefault()
    const found: typeof errors = {}
    if (!form.displayName.trim()) found.displayName = t('Enter the full name.')
    if (!isEmail(form.email)) found.email = t('Enter a valid email address.')
    if (!/^[a-zA-Z0-9._-]{3,64}$/.test(form.username.trim()))
      found.username = t('Use 3 to 64 letters, digits, dots, dashes or underscores.')
    if (needsClinic && !form.clinicId) found.clinicId = t('Choose a clinic.')
    setErrors(found)
    if (Object.keys(found).length === 0) create.mutate()
  }

  if (create.isSuccess)
    return (
      <Dialog title={t('User created')} onClose={null}>
        <p>
          {t('Email')}: <strong>{form.email.trim().toLowerCase()}</strong>
        </p>
        <PasswordOnce user={form.displayName.trim()} password={password} onClose={onClose} />
      </Dialog>
    )
  return (
    <Dialog title={t('Create user')} onClose={create.isPending ? null : onClose}>
      <form onSubmit={submit} noValidate className="stack">
        <Field label={t('Full name')} error={errors.displayName}>
          {(p) => (
            <input
              {...p}
              autoComplete="off"
              value={form.displayName}
              onChange={(e) => set({ displayName: e.target.value })}
            />
          )}
        </Field>
        <Field label={t('Email')} hint={t('Used to sign in.')} error={errors.email}>
          {(p) => (
            <input
              {...p}
              type="email"
              autoComplete="off"
              autoCapitalize="none"
              spellCheck={false}
              value={form.email}
              onChange={(e) => set({ email: e.target.value })}
            />
          )}
        </Field>
        <Field label={t('Username')} error={errors.username}>
          {(p) => (
            <input
              {...p}
              autoComplete="off"
              autoCapitalize="none"
              spellCheck={false}
              value={form.username}
              onChange={(e) => set({ username: e.target.value })}
            />
          )}
        </Field>
        <Field label={t('Role')}>
          {(p) => (
            <select {...p} value={form.role} onChange={(e) => set({ role: e.target.value as Role })}>
              {roles.map((r) => (
                <option key={r} value={r}>
                  {roleName[r]}
                </option>
              ))}
            </select>
          )}
        </Field>
        {needsClinic && (
          <Field label={t('Clinic')} error={errors.clinicId}>
            {(p) => (
              <select {...p} value={form.clinicId} onChange={(e) => set({ clinicId: e.target.value })}>
                <option value="">{clinics.isPending ? t('Loading clinics…') : t('Choose a clinic')}</option>
                {clinics.data?.map((c) => (
                  <option key={c.id} value={c.id}>
                    {c.name}, {c.district}
                  </option>
                ))}
              </select>
            )}
          </Field>
        )}
        {clinics.error && <ErrorNote error={clinics.error} onRetry={() => clinics.refetch()} />}
        {create.error && !errors.username && !errors.email && <ErrorNote error={create.error} />}
        <p className="small">{t('A temporary password is made for you and shown after the account is created.')}</p>
        <div className="actions">
          <button className="btn" disabled={create.isPending}>
            {create.isPending ? t('Creating…') : t('Create user')}
          </button>
          <button type="button" className="btn plain" disabled={create.isPending} onClick={onClose}>
            {t('Cancel')}
          </button>
        </div>
      </form>
    </Dialog>
  )
}

type Action = 'reset' | 'signOut' | 'activate' | 'deactivate'

function ManageUser({ user, onClose }: { user: User; onClose: () => void }) {
  const queries = useQueryClient()
  const [action, setAction] = useState<Action | null>(null)
  const [password] = useState(makePassword)
  const run = useMutation({
    mutationFn: (a: Action) => {
      const path = `/admin/users/${user.id}/`
      switch (a) {
        case 'reset':
          return api(path + 'reset-password', { method: 'POST', body: { newPassword: password } })
        case 'signOut':
          return api(path + 'revoke-tokens', { method: 'POST' })
        default:
          return api(path + a, { method: 'POST' })
      }
    },
    onSuccess: () => queries.invalidateQueries({ queryKey: ['users'] }),
  })

  const actions: Record<Action, { label: string; about: string; done: string }> = {
    reset: {
      label: t('Reset password'),
      about: t('Makes a new temporary password. The old one stops working and {name} is signed out at once.', {
        name: user.displayName,
      }),
      done: t('Password reset'),
    },
    signOut: {
      label: t('Sign out everywhere'),
      about: t(
        'Ends every session at once, for example after a lost phone. They can sign in again with their password.',
      ),
      done: t('{name} is signed out everywhere.', { name: user.displayName }),
    },
    deactivate: {
      label: t('Deactivate account'),
      about: t(
        '{name} is signed out at once and cannot sign in. Their records stay. You can activate the account again.',
        { name: user.displayName },
      ),
      done: t('The account of {name} is deactivated.', { name: user.displayName }),
    },
    activate: {
      label: t('Activate account'),
      about: t('{name} can sign in again with their old password.', { name: user.displayName }),
      done: t('The account of {name} is active.', { name: user.displayName }),
    },
  }

  if (run.isSuccess && action)
    return (
      <Dialog
        title={action === 'reset' ? t('Password reset') : t('Done')}
        onClose={action === 'reset' ? null : onClose}
      >
        {action === 'reset' ? (
          <PasswordOnce user={user.displayName} password={password} onClose={onClose} />
        ) : (
          <>
            <p>{actions[action].done}</p>
            <div className="actions">
              <button type="button" className="btn" onClick={onClose}>
                {t('Close')}
              </button>
            </div>
          </>
        )}
      </Dialog>
    )
  if (action)
    return (
      <Dialog title={actions[action].label} onClose={run.isPending ? null : () => setAction(null)}>
        <p>{actions[action].about}</p>
        {run.error && <ErrorNote error={run.error} />}
        <div className="actions">
          <button type="button" className="btn" disabled={run.isPending} onClick={() => run.mutate(action)}>
            {run.isPending ? t('Saving…') : actions[action].label}
          </button>
          <button
            type="button"
            className="btn plain"
            disabled={run.isPending}
            onClick={() => {
              run.reset()
              setAction(null)
            }}
          >
            {t('Back')}
          </button>
        </div>
      </Dialog>
    )
  const available: Action[] = ['reset', 'signOut', user.isActive ? 'deactivate' : 'activate']
  return (
    <Dialog title={user.displayName} onClose={onClose}>
      <dl className="facts">
        <dt>{t('Email')}</dt>
        <dd>{user.email}</dd>
        <dt>{t('Username')}</dt>
        <dd>{user.username}</dd>
        <dt>{t('Role')}</dt>
        <dd>{roleName[user.role]}</dd>
        <dt>{t('Clinic')}</dt>
        <dd>{user.clinic?.name ?? t('All clinics')}</dd>
        <dt>{t('Status')}</dt>
        <dd>{user.isActive ? t('Active') : t('Deactivated')}</dd>
      </dl>
      <ul className="menu">
        {available.map((a) => (
          <li key={a}>
            <button type="button" className="link" onClick={() => setAction(a)}>
              {actions[a].label}
            </button>
          </li>
        ))}
      </ul>
      <div className="actions">
        <button type="button" className="btn plain" onClick={onClose}>
          {t('Close')}
        </button>
      </div>
    </Dialog>
  )
}
