import { ref } from 'vue'

/** The message shown in the bottom-right toast (empty = hidden). Same behaviour as the prototype's `notice`. */
export const notice = ref('')
let timer: ReturnType<typeof setTimeout> | undefined
export function notify(message: string) {
  notice.value = message
  clearTimeout(timer)
  if (message) timer = setTimeout(() => (notice.value = ''), 6000)
}
