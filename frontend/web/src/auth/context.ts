import { createContext, useContext } from 'react'
import type { User } from '../api/types'

export interface Auth {
  status: 'loading' | 'unreachable' | 'signedOut' | 'signedIn'
  user: User | null
  notice: string | null
  signIn: (email: string, password: string) => Promise<void>
  signOut: () => void
  retry: () => void
}

export const AuthContext = createContext<Auth | null>(null)

export function useAuth(): Auth {
  const auth = useContext(AuthContext)
  if (!auth) throw new Error('AuthProvider is missing')
  return auth
}
