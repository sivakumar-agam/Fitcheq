<script setup lang="ts">
import Icon, { type IconName } from './Icon.vue'

/** What a list shows when there is nothing in it: what belongs here, and the next step if there is one. */
withDefaults(defineProps<{ title: string; text?: string; icon?: IconName; compact?: boolean }>(), { icon: 'dumbbell' })
</script>

<template>
  <div :class="`flex flex-col items-center text-center ${compact ? 'px-4 py-6' : 'px-4 py-12'}`">
    <span class="mb-3 grid size-12 place-items-center rounded-xl border border-[#534522] bg-[#302819] text-gold"><Icon :name="icon" :size="compact ? 20 : 24" /></span>
    <p class="font-bold">{{ title }}</p>
    <p v-if="text" class="mt-1 max-w-sm text-sm leading-6 text-muted">{{ text }}</p>
    <div v-if="$slots.default" class="mt-4 flex flex-wrap justify-center gap-2"><slot /></div>
  </div>
</template>
