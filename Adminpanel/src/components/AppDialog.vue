<script setup lang="ts">
import { nextTick, onMounted, ref } from 'vue'
import Dialog from './Dialog.vue'
import { button, dangerButton, errorNotice, primary } from '../lib/ui'

/** A confirm dialog around the shared Dialog: a form with fields, an error line and Cancel/confirm buttons. Mount it with v-if. */
defineProps<{ open: boolean; title: string; confirmLabel?: string; danger?: boolean; busy?: boolean; error?: string; wide?: boolean }>()
const emit = defineEmits<{ close: []; confirm: [] }>()
const body = ref<HTMLElement>()
onMounted(() => {
  // Typing can start at once: the first field gets the focus.
  void nextTick(() => body.value?.querySelector<HTMLElement>('input:not([disabled]):not([type=hidden]), select:not([disabled]), textarea:not([disabled])')?.focus())
})
</script>

<template>
  <Dialog :title="title" :wide="wide" @close="emit('close')">
    <form @submit.prevent="emit('confirm')">
      <div ref="body" class="space-y-4">
        <slot />
        <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
      </div>
      <div class="mt-5 flex flex-wrap justify-end gap-2">
        <slot name="foot" />
        <button type="button" :class="button" @click="emit('close')">{{ confirmLabel ? 'Cancel' : 'Done' }}</button>
        <button v-if="confirmLabel" type="submit" :class="danger ? dangerButton : primary" :disabled="busy">{{ busy ? 'Working…' : confirmLabel }}</button>
      </div>
    </form>
  </Dialog>
</template>
