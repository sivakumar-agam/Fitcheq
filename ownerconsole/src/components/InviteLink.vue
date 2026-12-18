<script setup lang="ts">
import { computed, ref } from 'vue'

const props = defineProps<{ token: string }>()
const link = computed(() => `${location.origin}/invite/${props.token}`)
const copied = ref(false)

async function copy() {
  await navigator.clipboard.writeText(link.value)
  copied.value = true
  setTimeout(() => (copied.value = false), 2000)
}
</script>

<template>
  <div class="stack-sm">
    <div class="copybox">
      <code>{{ link }}</code>
      <button type="button" class="btn" @click="copy">{{ copied ? 'Copied' : 'Copy' }}</button>
    </div>
    <p class="muted small">
      Send this link to the owner yourself (WhatsApp, SMS or email). It is shown only once and works one time.
      Automatic sending is not connected yet.
    </p>
  </div>
</template>
