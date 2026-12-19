<script setup lang="ts">
import type { RouteLocationRaw } from 'vue-router'
import GymArt from './GymArt.vue'
import Icon, { type IconName } from './Icon.vue'

/** The top of every screen: where you are, what it is for, and the primary action on the right. */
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
  <header :class="hero ? 'hero' : 'page-head'">
    <GymArt v-if="hero" variant="hero" class="hero-art" />
    <span v-if="icon" class="tile"><Icon :name="icon" :size="hero ? 24 : 20" /></span>
    <div class="grow head-text">
      <RouterLink v-if="back" :to="back.to" class="back" :aria-label="`Back to ${back.label.toLowerCase()}`"><Icon name="arrow-left" :size="14" />{{ back.label }}</RouterLink>
      <p v-else-if="eyebrow" class="eyebrow">{{ eyebrow }}</p>
      <div class="title-row"><h1>{{ title }}</h1><slot name="badges" /></div>
      <p v-if="description || $slots.default" class="muted desc"><slot>{{ description }}</slot></p>
    </div>
    <div v-if="$slots.actions" class="page-actions"><slot name="actions" /></div>
  </header>
</template>
