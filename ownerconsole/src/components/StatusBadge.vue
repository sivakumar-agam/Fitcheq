<script setup lang="ts">
import { statusText, tone } from '../lib/format'
defineProps<{ status: string | null | undefined }>()
</script>

<template>
  <span class="badge" :class="tone(status)">{{ statusText(status ?? '') }}</span>
</template>
