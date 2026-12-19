import { reactive } from 'vue'

export type ToastTone = 'success' | 'info' | 'danger'
export const toasts = reactive<{ id: number; text: string; tone: ToastTone }[]>([])
let next = 1

/** Short confirmation after something worked. Errors stay inline, next to what failed. */
export function toast(text: string, tone: ToastTone = 'success') {
  const id = next++
  toasts.push({ id, text, tone })
  setTimeout(() => {
    const at = toasts.findIndex((t) => t.id === id)
    if (at >= 0) toasts.splice(at, 1)
  }, 3500)
}
