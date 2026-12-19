/** Public marketing site, where the legal documents live. */
export const SITE_URL = ((import.meta.env.VITE_SITE_URL as string | undefined) ?? 'http://localhost:5173').replace(/\/+$/, '')
