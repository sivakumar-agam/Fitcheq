/** Last successful result of each screen's loader, so a return visit paints at once. Kept in memory only. */
const cache = new Map<string, unknown>()

export const loadCache = {
  has: (key: string) => cache.has(key),
  get: <T>(key: string) => cache.get(key) as T,
  set: (key: string, value: unknown) => void cache.set(key, value),
}

/** Called on sign-in and sign-out, so one person's data is never shown to the next. */
export const clearLoadCache = () => cache.clear()
