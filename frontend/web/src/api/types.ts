export type Role = 'health_worker' | 'specialist' | 'clinic_admin' | 'super_admin'

export interface Clinic {
  id: string
  name: string
  code: string
  district: string
  province: string
  createdAt: string
}

export interface User {
  id: string
  email: string
  username: string
  displayName: string
  role: Role
  language: string
  isActive: boolean
  clinic: Clinic | null
}

export interface Tokens {
  accessToken: string
  refreshToken: string
  expiresIn: number
}
