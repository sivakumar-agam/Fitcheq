<script setup lang="ts">
import { ref, watch } from 'vue'
import Icon from './Icon.vue'
import { toasts } from '../lib/toast'

/** Shows toasts in the browser's top layer (a manual popover), so they stay visible above an open dialog. */
const host = ref<HTMLElement>()
watch(
  () => toasts.length,
  (count) => {
    const el = host.value
    if (!el || typeof el.showPopover !== 'function') return
    try {
      if (el.matches(':popover-open')) el.hidePopover()
      if (count) el.showPopover() // re-shown so it sits above a dialog opened since
    } catch {
      el.removeAttribute('popover') // falls back to a fixed layer
    }
  },
  { flush: 'post' },
)
const TONE = { success: 'text-[#86e0a8]', info: 'text-[#9cc2ff]', danger: 'text-[#ff9b9b]' }
</script>

<template>
  <div ref="host" popover="manual" role="status" aria-live="polite" class="fixed inset-auto right-4 bottom-4 left-auto m-0 flex max-w-[calc(100%-2rem)] flex-col gap-2 overflow-visible border-0 bg-transparent p-0">
    <div v-for="t in toasts" :key="t.id" class="flex items-center gap-3 rounded-xl border border-edge bg-panel px-4 py-3 text-sm text-ink shadow-xl">
      <span :class="TONE[t.tone]"><Icon :name="t.tone === 'danger' ? 'alert' : t.tone === 'info' ? 'info' : 'check'" :size="16" /></span><span>{{ t.text }}</span>
    </div>
  </div>
</template>
