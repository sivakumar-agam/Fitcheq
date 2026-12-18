<script setup lang="ts">
import { ref, watch } from 'vue'

const props = defineProps<{ open: boolean; title: string; confirmLabel?: string; danger?: boolean; busy?: boolean; error?: string }>()
const emit = defineEmits<{ close: []; confirm: [] }>()
const dialog = ref<HTMLDialogElement>()

watch(
  () => [props.open, dialog.value] as const,
  ([open, el]) => {
    if (!el) return
    if (open && !el.open) el.showModal()
    if (!open && el.open) el.close()
  },
  { immediate: true },
)
</script>

<template>
  <dialog ref="dialog" @close="emit('close')">
    <form @submit.prevent="emit('confirm')">
      <div class="body stack">
        <h2 style="font-size: 17px">{{ title }}</h2>
        <slot />
        <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
      </div>
      <div class="foot">
        <button type="button" class="btn" @click="emit('close')">Cancel</button>
        <button v-if="confirmLabel" type="submit" class="btn" :class="danger ? 'danger' : 'primary'" :disabled="busy">
          {{ busy ? 'Working…' : confirmLabel }}
        </button>
      </div>
    </form>
  </dialog>
</template>
