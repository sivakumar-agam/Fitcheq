<script setup lang="ts">
import { paths, type IconName } from './paths'
withDefaults(defineProps<{ name: IconName; size?: number }>(), { size: 18 })
</script>

<template>
  <svg :width="size" :height="size" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" class="shrink-0" aria-hidden="true"><path :d="paths[name]" /></svg>
</template>
