import { useQuery } from '@tanstack/react-query'
import { useAuth } from '../auth/context'
import { api } from './client'
import type { Clinic, User } from './types'

export function useClinics(enabled = true) {
  return useQuery({
    queryKey: ['clinics'],
    enabled,
    queryFn: async ({ signal }) =>
      (await api<{ clinics: Clinic[] | null }>('/admin/clinics', { signal })).clinics ?? [],
  })
}

export const useUsers = () =>
  useQuery({
    queryKey: ['users'],
    queryFn: async ({ signal }) => (await api<{ users: User[] | null }>('/admin/users', { signal })).users ?? [],
  })

export function useUser(): User {
  const { user } = useAuth()
  if (!user) throw new Error('useUser needs a signed-in user')
  return user
}
