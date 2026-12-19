import { reactive } from 'vue'
import { clearLoadCache } from './loadCache'

const BASE = (import.meta.env.VITE_API_URL as string | undefined) ?? 'http://localhost:3000/v1'
const TOKEN_KEY = 'fitcheq.console.token'

export type Role = 'owner' | 'admin' | 'accountant' | 'receptionist' | 'trainer' | 'member'
export interface Me { id: string; name: string; phone: string; role: Role; tenantId: string; profileId: string | null; access: 'full' | 'read_only' }

/** Who is signed in. The token lives in sessionStorage: closing the tab signs the person out. */
export const session = reactive<{ me: Me | null; gymName: string; ready: boolean }>({ me: null, gymName: '', ready: false })

export class ApiError extends Error {
  status: number
  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export async function api<T = any>(path: string, options: { method?: string; body?: unknown; query?: Record<string, unknown> } = {}): Promise<T> {
  const url = new URL(BASE + path)
  for (const [key, value] of Object.entries(options.query ?? {})) {
    if (value !== undefined && value !== '' && value !== null) url.searchParams.set(key, String(value))
  }
  const token = sessionStorage.getItem(TOKEN_KEY)
  let response: Response
  try {
    response = await fetch(url, {
      method: options.method ?? (options.body === undefined ? 'GET' : 'POST'),
      headers: {
        ...(options.body === undefined ? {} : { 'content-type': 'application/json' }),
        ...(token ? { authorization: `Bearer ${token}` } : {}),
      },
      body: options.body === undefined ? undefined : JSON.stringify(options.body),
    })
  } catch {
    throw new ApiError(0, 'Cannot reach the server. Check that the API is running.')
  }
  // A change was made: whatever screens remembered may now be out of date, so they must load afresh.
  if (response.ok && (options.method ?? (options.body === undefined ? 'GET' : 'POST')) !== 'GET') clearLoadCache()
  if (response.status === 204) return undefined as T
  const data = await response.json().catch(() => null)
  if (!response.ok) {
    if (response.status === 401 && token && !path.endsWith('/sign-in')) {
      signOut()
      location.assign('/login?expired=1')
    }
    const message = Array.isArray(data?.message) ? data.message.join('. ') : data?.message
    throw new ApiError(response.status, message ?? `Request failed (${response.status})`)
  }
  return data as T
}

export interface GymChoice { tenantId: string; gymName: string; role: Role }

/** Returns the gyms to choose from when the person belongs to several, or null once signed in. */
export async function signIn(phone: string, password: string, tenantId?: string): Promise<GymChoice[] | null> {
  const result = await api('/auth/sign-in', { body: { phone, password, tenantId } })
  if (result.choices) return result.choices
  clearLoadCache()
  sessionStorage.setItem(TOKEN_KEY, result.accessToken)
  session.gymName = result.gym.name
  sessionStorage.setItem('fitcheq.console.gym', result.gym.name)
  session.me = await api<Me>('/auth/me')
  return null
}

export function signOut() {
  clearLoadCache()
  sessionStorage.removeItem(TOKEN_KEY)
  session.me = null
}

export async function restoreSession() {
  if (sessionStorage.getItem(TOKEN_KEY)) {
    try {
      session.me = await api<Me>('/auth/me')
      session.gymName = sessionStorage.getItem('fitcheq.console.gym') ?? ''
    } catch {
      /* api() already cleared an expired token */
    }
  }
  session.ready = true
}

const is = (...roles: Role[]) => () => !!session.me && roles.includes(session.me.role)
/** Mirrors GymPolicy on the server, which stays the authority; this only hides what would be refused. */
export const can = {
  manageMembers: is('owner', 'admin', 'receptionist'),
  manageStaff: is('owner', 'admin'),
  viewStaff: is('owner', 'admin', 'accountant', 'receptionist', 'trainer'),
  viewFees: is('owner', 'admin', 'accountant', 'receptionist'),
  manageFees: is('owner', 'admin', 'accountant', 'receptionist'),
  coach: is('owner', 'admin', 'trainer'),
  viewReports: is('owner', 'admin', 'accountant'),
  seeAllTrainers: is('owner', 'admin'),
  /** A gym in its grace period can read but not change anything. */
  writable: () => session.me?.access === 'full',
}

export const errorText = (error: unknown) => (error instanceof Error ? error.message : 'Something went wrong')
