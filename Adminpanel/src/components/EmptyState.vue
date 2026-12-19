<script setup lang="ts">
import Icon, { type IconName } from './Icon.vue'

/** What a list shows when there is nothing in it: what belongs here, and the next step if there is one. */
withDefaults(defineProps<{ title: string; text?: string; icon?: IconName; compact?: boolean }>(), { icon: 'dumbbell' })
</script>

<template>
  <div class="empty-state" :class="{ compact }">
    <span class="empty-art"><Icon :name="icon" :size="compact ? 20 : 26" /></span>
    <p class="empty-title">{{ title }}</p>
    <p v-if="text" class="muted small empty-text">{{ text }}</p>
    <div v-if="$slots.default" class="empty-action"><slot /></div>
  </div>
</template>
