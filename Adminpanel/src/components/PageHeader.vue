<script setup lang="ts">
import type { RouteLocationRaw } from 'vue-router'
import Icon, { type IconName } from './Icon.vue'

/** The top of every screen: a gold-tinted banner with where you are, what it is for, and the primary action on the right. */
defineProps<{
  title: string
  eyebrow?: string
  description?: string
  icon?: IconName
  back?: { to: RouteLocationRaw; label: string }
  hero?: boolean
}>()
</script>

<template>
  <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
    <svg aria-hidden="true" viewBox="0 0 340 160" class="pointer-events-none absolute -right-6 -bottom-16 -z-10 w-[360px] text-gold/20" fill="none" stroke="currentColor">
      <circle v-for="r in [32, 50, 68, 86, 104]" :key="r" cx="218" cy="91" :r="r" />
      <path d="M204 77h27m-27 9h27m-25-9c18 0 20 18 0 18l19 17" stroke-width="1.5" />
    </svg>
    <div class="min-w-0">
      <RouterLink v-if="back" :to="back.to" class="mb-2 inline-flex items-center gap-1.5 text-sm font-semibold text-gold hover:underline" :aria-label="`Back to ${back.label.toLowerCase()}`"><Icon name="arrow-left" :size="15" />{{ back.label }}</RouterLink>
      <p v-else-if="eyebrow || icon" class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon v-if="icon" :name="icon" :size="17" />{{ eyebrow }}</p>
      <div class="flex flex-wrap items-center gap-3"><h1 class="text-3xl font-extrabold tracking-[-.05em] break-words sm:text-[42px] sm:leading-tight">{{ title }}</h1><slot name="badges" /></div>
      <p v-if="description || $slots.default" class="mt-2 max-w-3xl text-sm leading-6 text-muted"><slot>{{ description }}</slot></p>
    </div>
    <div v-if="$slots.actions" class="flex flex-wrap items-center gap-2"><slot name="actions" /></div>
  </header>
</template>
