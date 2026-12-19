/** Public marketing site, where the legal documents live. */
export const SITE_URL = ((import.meta.env.VITE_SITE_URL as string | undefined) ?? 'http://localhost:5173').replace(/\/+$/, '')

/** The gym owner console, where owner invite links open. */
export const CONSOLE_URL = ((import.meta.env.VITE_CONSOLE_URL as string | undefined) ?? 'http://localhost:5174').replace(/\/+$/, '')
