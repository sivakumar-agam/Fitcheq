<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { button } from './tokens'
import Icon from './Icon.vue'

/** A modal <dialog> in the prototype's style. Open it by mounting it (v-if); it emits `close` on Escape, backdrop click or the close button. */
const props = withDefaults(defineProps<{ title: string; wide?: boolean }>(), { wide: false })
const emit = defineEmits<{ close: [] }>()
const el = ref<HTMLDialogElement>()
onMounted(() => el.value?.showModal())
function backdrop(event: MouseEvent) { if (event.target === el.value) emit('close') }
</script>

<template>
  <dialog ref="el" aria-labelledby="dialog-title" :class="`m-auto max-h-[calc(100dvh-2rem)] w-[calc(100%-2rem)] ${props.wide ? 'max-w-2xl' : 'max-w-md'} overflow-y-auto rounded-2xl border border-edge bg-panel p-5 text-ink shadow-2xl backdrop:bg-black/70`" @cancel.prevent="emit('close')" @click="backdrop">
    <header class="mb-3 flex items-center justify-between gap-3"><h2 id="dialog-title" class="text-xl font-bold">{{ title }}</h2><button type="button" :class="`${button} size-11 px-0`" aria-label="Close dialog" @click="emit('close')"><Icon name="close" /></button></header>
    <slot />
  </dialog>
</template>
