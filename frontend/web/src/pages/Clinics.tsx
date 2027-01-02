import { useMutation, useQueryClient } from '@tanstack/react-query'
import { useState, type FormEvent } from 'react'
import { api } from '../api/client'
import { useClinics } from '../api/queries'
import { Dialog } from '../components/Dialog'
import { Field } from '../components/Field'
import { ErrorNote, Loaded, usePageTitle } from '../components/states'
import { formatDate } from '../lib/format'
import { Banner } from '../components/Banner'
import { Icon } from '../components/Icon'
import { t } from '../lib/i18n'

const provinces = ['Koshi', 'Madhesh', 'Bagmati', 'Gandaki', 'Lumbini', 'Karnali', 'Sudurpashchim']

export function Clinics() {
  usePageTitle(t('Clinics'))
  const [creating, setCreating] = useState(false)
  return (
    <>
      <Banner title={t('Clinics')} lead={t('Health posts and hospitals that use Shwaskar.')}>
        <button type="button" className="btn" onClick={() => setCreating(true)}>
          <Icon name="add" />
          {t('Create clinic')}
        </button>
      </Banner>
      <Loaded query={useClinics()}>
        {(list) =>
          list.length === 0 ? (
            <p className="empty">{t('No clinics yet. Create one before adding its staff.')}</p>
          ) : (
            <div className="card table-card">
              <table className="list clinics">
                <thead>
                  <tr>
                    <th scope="col">{t('Name')}</th>
                    <th scope="col">{t('Code')}</th>
                    <th scope="col">{t('District')}</th>
                    <th scope="col">{t('Province')}</th>
                    <th scope="col">{t('Created')}</th>
                  </tr>
                </thead>
                <tbody>
                  {list.map((c) => (
                    <tr key={c.id}>
                      <th scope="row" className="c-main">
                        {c.name}
                      </th>
                      <td data-label={t('Code')}>{c.code}</td>
                      <td data-label={t('District')}>{c.district}</td>
                      <td data-label={t('Province')}>{c.province}</td>
                      <td data-label={t('Created')}>{formatDate(c.createdAt)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )
        }
      </Loaded>
      {creating && <CreateClinic onClose={() => setCreating(false)} />}
    </>
  )
}

function CreateClinic({ onClose }: { onClose: () => void }) {
  const queries = useQueryClient()
  const [form, setForm] = useState({ name: '', code: '', district: '', province: '' })
  const [checked, setChecked] = useState(false)
  const create = useMutation({
    mutationFn: () => api('/admin/clinics', { method: 'POST', body: form }),
    onSuccess: async () => {
      await queries.invalidateQueries({ queryKey: ['clinics'] })
      onClose()
    },
  })

  function submit(e: FormEvent) {
    e.preventDefault()
    setChecked(true)
    if (Object.values(form).every((v) => v.trim())) create.mutate()
  }
  const error = (key: keyof typeof form, message: string) => (checked && !form[key].trim() ? message : undefined)
  const input = (key: keyof typeof form, label: string, message: string, hint?: string) => (
    <Field label={label} hint={hint} error={error(key, message)}>
      {(p) => (
        <input
          {...p}
          autoComplete="off"
          value={form[key]}
          onChange={(e) => setForm((f) => ({ ...f, [key]: e.target.value }))}
        />
      )}
    </Field>
  )

  return (
    <Dialog title={t('Create clinic')} onClose={create.isPending ? null : onClose}>
      <form onSubmit={submit} noValidate className="stack">
        {input('name', t('Name'), t('Enter the name.'))}
        {input('code', t('Code'), t('Enter a code.'), t('Short and unique, for example GHD-001'))}
        {input('district', t('District'), t('Enter the district.'))}
        <Field label={t('Province')} error={error('province', t('Choose the province.'))}>
          {(p) => (
            <select {...p} value={form.province} onChange={(e) => setForm((f) => ({ ...f, province: e.target.value }))}>
              <option value="">{t('Choose a province')}</option>
              {provinces.map((x) => (
                <option key={x}>{x}</option>
              ))}
            </select>
          )}
        </Field>
        {create.error && <ErrorNote error={create.error} />}
        <div className="actions">
          <button className="btn" disabled={create.isPending}>
            {create.isPending ? t('Creating…') : t('Create clinic')}
          </button>
          <button type="button" className="btn plain" disabled={create.isPending} onClick={onClose}>
            {t('Cancel')}
          </button>
        </div>
      </form>
    </Dialog>
  )
}
