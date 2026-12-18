<script setup lang="ts">
import { label, tone } from '../lib/format'
defineProps<{ status: string | null | undefined }>()
</script>

<template>
  <span class="badge" :class="tone(status)">{{ label(status) }}</span>
</template>
