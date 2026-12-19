<script setup lang="ts">
defineProps<{ number: string; title: string; note: string }>()
</script>
<template>
  <fieldset class="relative min-w-0 rounded-xl border border-edge bg-[#1b1b1e] px-4 pt-2 pb-4">
    <legend class="ml-0.5 px-2 text-base font-bold"><span class="mr-2 font-mono text-sm font-semibold text-gold">{{ number }}</span>{{ title }}</legend>
    <p class="mb-3 text-sm leading-5 text-muted">{{ note }}</p>
    <div class="grid gap-x-3 gap-y-3.5 sm:grid-cols-2"><slot /></div>
  </fieldset>
</template>
