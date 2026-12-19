<script setup lang="ts">
import { computed, ref } from 'vue'
import Icon from './Icon.vue'
import { toast } from '../lib/toast'
import { CONSOLE_URL } from '../lib/site'

const props = defineProps<{ token: string }>()
const link = computed(() => `${CONSOLE_URL}/invite/${props.token}`)
const copied = ref(false)
const code = ref<HTMLElement>()

async function copy() {
  try {
    await navigator.clipboard.writeText(link.value)
    copied.value = true
    toast('Invite link copied')
    setTimeout(() => (copied.value = false), 2000)
  } catch {
    // No clipboard permission: select the link so it can be copied by hand.
    if (code.value) getSelection()?.selectAllChildren(code.value)
  }
}
</script>

<template>
  <div class="stack-sm">
    <div class="copybox">
      <code ref="code">{{ link }}</code>
      <button type="button" class="btn" @click="copy"><Icon :name="copied ? 'check' : 'copy'" :size="16" />{{ copied ? 'Copied' : 'Copy' }}</button>
    </div>
    <p class="muted small">
      Send this link yourself (WhatsApp, SMS or email). It is shown only once and works one time.
      Automatic sending is not connected yet.
    </p>
  </div>
</template>
