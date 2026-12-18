import { onMounted, ref, type Ref } from 'vue'
import { errorText } from './api'

/** Loads data when the view mounts, and exposes loading and error states plus a reload. */
export function useLoad<T>(loader: () => Promise<T>) {
  const data = ref<T | null>(null) as Ref<T | null>
  const loading = ref(true)
  const error = ref('')
  async function reload() {
    error.value = ''
    try {
      data.value = await loader()
    } catch (e) {
      error.value = errorText(e)
    } finally {
      loading.value = false
    }
  }
  onMounted(reload)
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
