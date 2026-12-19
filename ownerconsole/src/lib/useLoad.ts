import { onMounted, ref, type Ref } from 'vue'
import { errorText } from './api'
import { loadCache } from './loadCache'

/**
 * Loads data when the view mounts, and exposes loading and error states plus a reload.
 *
 * Stale-while-revalidate: the last successful result for this screen and loader is shown at once
 * (loading is false) and refreshed silently. Pass `{ fresh: true }` for data that is edited in place,
 * so a background refresh can never replace what someone is typing.
 */
export function useLoad<T>(loader: () => Promise<T>, options: { fresh?: boolean } = {}) {
  const key = location.pathname + location.search + loader.toString()
  const remembered = !options.fresh && loadCache.has(key)
  const data = ref<T | null>(remembered ? loadCache.get<T>(key) : null) as Ref<T | null>
  const loading = ref(!remembered)
  const error = ref('')
  let latest = 0
  async function refresh(silent: boolean) {
    const run = ++latest
    error.value = ''
    try {
      const value = await loader()
      if (run !== latest) return // a newer reload (a changed filter) has replaced this one
      data.value = value
      if (!options.fresh) loadCache.set(key, value)
    } catch (e) {
      // A failed silent refresh keeps what is on screen; everything else reports the error.
      if (run === latest && !silent) error.value = errorText(e)
    } finally {
      if (run === latest) loading.value = false
    }
  }
  const reload = () => refresh(false)
  onMounted(() => refresh(remembered))
  return { data, loading, error, reload }
}

/** Runs one action at a time, keeping its busy and error state for the form that triggered it. */
export function useAction() {
  const busy = ref(false)
  const error = ref('')
  async function run(action: () => Promise<unknown>): Promise<boolean> {
    busy.value = true
    error.value = ''
    try {
      await action()
      return true
    } catch (e) {
      error.value = errorText(e)
      return false
    } finally {
      busy.value = false
    }
  }
  return { busy, error, run }
}
