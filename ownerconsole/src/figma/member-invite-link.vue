<script setup lang="ts">
import { computed, ref } from 'vue'
import MIcon from './MIcon.vue'
import { notify } from './notice'
import { button } from './tokens'

/** The one-time link a member opens to set a password; shown once, copied by hand or with the button. */
const props = defineProps<{ token: string }>()
const link = computed(() => `${location.origin}/invite/${props.token}`)
const copied = ref(false)
const code = ref<HTMLElement>()
async function copy() {
  try {
    await navigator.clipboard.writeText(link.value)
    copied.value = true
    notify('Invite link copied.')
    setTimeout(() => (copied.value = false), 2000)
  } catch {
    if (code.value) getSelection()?.selectAllChildren(code.value)
  }
}
</script>

<template>
  <div class="space-y-2">
    <div class="flex flex-wrap items-center gap-2 rounded-lg border border-edge bg-canvas p-2">
      <code ref="code" class="min-w-0 flex-1 px-1 font-mono text-sm break-all text-gold">{{ link }}</code>
      <button type="button" :class="button" @click="copy"><MIcon :name="copied ? 'check' : 'copy'" :size="16" />{{ copied ? 'Copied' : 'Copy' }}</button>
    </div>
    <p class="text-sm text-muted">Send this link yourself (WhatsApp, SMS or email). It is shown only once and works one time. Automatic sending is not connected yet.</p>
  </div>
</template>
