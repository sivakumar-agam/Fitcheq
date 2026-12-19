import { reactive } from 'vue'
import { clearLoadCache } from './loadCache'

const BASE = (import.meta.env.VITE_API_URL as string | undefined) ?? 'http://localhost:3000/v1'
const TOKEN_KEY = 'fitcheq.admin.token'

export type Role = 'super_admin' | 'support' | 'finance'
export interface Admin { id: string; email: string; name: string; role: Role }

/** Who is signed in. The token lives in sessionStorage: closing the tab signs the admin out. */
export const session = reactive<{ admin: Admin | null; ready: boolean }>({ admin: null, ready: false })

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

export async function signIn(email: string, password: string) {
  const result = await api<{ accessToken: string; admin: Admin }>('/platform/auth/sign-in', { body: { email, password } })
  clearLoadCache()
  sessionStorage.setItem(TOKEN_KEY, result.accessToken)
  session.admin = result.admin
}

export function signOut() {
  clearLoadCache()
  sessionStorage.removeItem(TOKEN_KEY)
  session.admin = null
}

/** Restores the session on page load, if the stored token still works. */
export async function restoreSession() {
  if (sessionStorage.getItem(TOKEN_KEY)) {
    try {
      session.admin = await api<Admin>('/platform/auth/me')
    } catch {
      /* api() already cleared an expired token */
    }
  }
  session.ready = true
}

/** Mirrors PlatformPolicy on the server, which stays the authority; this only hides what would be refused. */
export const can = {
  manageGyms: () => session.admin?.role === 'super_admin' || session.admin?.role === 'support',
  manageBilling: () => session.admin?.role === 'super_admin' || session.admin?.role === 'finance',
  managePlatform: () => session.admin?.role === 'super_admin',
}

export const errorText = (error: unknown) => (error instanceof Error ? error.message : 'Something went wrong')
