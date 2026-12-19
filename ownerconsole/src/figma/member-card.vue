<script setup lang="ts">
defineProps<{ title: string }>()
</script>

<template>
  <section class="min-w-0 rounded-2xl border border-edge bg-panel shadow-business-card">
    <header class="flex flex-wrap items-center justify-between gap-3 border-b border-edge px-4 py-3 sm:px-5"><h2 class="font-bold">{{ title }}</h2><slot name="action" /></header>
    <div class="p-4 sm:p-5"><slot /></div>
  </section>
</template>
