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
</script>

<template>
  <div ref="host" class="toasts" popover="manual" role="status" aria-live="polite">
    <TransitionGroup name="toast">
      <div v-for="t in toasts" :key="t.id" class="toast" :class="t.tone">
        <Icon :name="t.tone === 'danger' ? 'alert' : t.tone === 'info' ? 'info' : 'check'" :size="16" /><span>{{ t.text }}</span>
      </div>
    </TransitionGroup>
  </div>
</template>
