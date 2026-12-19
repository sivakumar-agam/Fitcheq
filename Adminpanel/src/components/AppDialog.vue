<script setup lang="ts">
import { nextTick, ref, useId, watch } from 'vue'
import Icon from './Icon.vue'

const props = defineProps<{ open: boolean; title: string; confirmLabel?: string; danger?: boolean; busy?: boolean; error?: string; wide?: boolean }>()
const emit = defineEmits<{ close: []; confirm: [] }>()
const dialog = ref<HTMLDialogElement>()
const titleId = useId()

watch(
  () => [props.open, dialog.value] as const,
  ([open, el]) => {
    if (!el) return
    if (open && !el.open) {
      el.showModal()
      // Typing can start at once: the first field gets the focus, or the main button when there are no fields.
      void nextTick(() => {
        const first = el.querySelector<HTMLElement>('.body input:not([disabled]):not([type=hidden]), .body select:not([disabled]), .body textarea:not([disabled])')
        ;(first ?? el.querySelector<HTMLElement>('.foot .btn:last-child'))?.focus()
      })
    }
    if (!open && el.open) el.close()
  },
  { immediate: true },
)
</script>

<template>
  <dialog ref="dialog" :class="{ wide }" :aria-labelledby="titleId" @close="emit('close')">
    <form @submit.prevent="emit('confirm')">
      <div class="dialog-head">
        <h2 :id="titleId">{{ title }}</h2>
        <button type="button" class="icon-plain" aria-label="Close" @click="emit('close')"><Icon name="x" :size="18" /></button>
      </div>
      <div class="body stack">
        <slot />
        <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
      </div>
      <div class="foot">
        <slot name="foot" />
        <button type="button" class="btn" @click="emit('close')">{{ confirmLabel ? 'Cancel' : 'Done' }}</button>
        <button v-if="confirmLabel" type="submit" class="btn" :class="danger ? 'danger' : 'primary'" :disabled="busy">
          {{ busy ? 'Working…' : confirmLabel }}
        </button>
      </div>
    </form>
  </dialog>
</template>
