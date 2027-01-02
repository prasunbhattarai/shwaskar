import type { Role } from '../api/types'
import type { IconName } from '../components/iconPaths'
import { t } from './i18n'

export interface Area {
  path: string
  label: string
  icon: IconName
  roles: Role[]
}

const admins: Role[] = ['clinic_admin', 'super_admin']

export const areas: Area[] = [
  { path: '/users', label: t('Users'), icon: 'users', roles: admins },
  { path: '/clinics', label: t('Clinics'), icon: 'clinics', roles: ['super_admin'] },
]

export const areasFor = (role: Role) => areas.filter((a) => a.roles.includes(role))

export const homeFor = (role: Role) => (role === 'health_worker' ? null : (areasFor(role)[0]?.path ?? '/account'))

export function canOpen(role: Role, path: string): boolean {
  const area = areas.find((a) => path === a.path || path.startsWith(a.path + '/'))
  return !area || area.roles.includes(role)
}

export const roleName: Record<Role, string> = {
  health_worker: t('Health worker'),
  specialist: t('Specialist'),
  clinic_admin: t('Clinic admin'),
  super_admin: t('Super admin'),
}

export const creatableRoles = (role: Role): Role[] =>
  role === 'super_admin'
    ? ['clinic_admin', 'specialist', 'health_worker', 'super_admin']
    : ['health_worker', 'specialist']

export function canManage(admin: { id: string; role: Role }, target: { id: string; role: Role }): boolean {
  if (admin.id === target.id) return false
  return admin.role === 'super_admin' || target.role === 'health_worker' || target.role === 'specialist'
}
