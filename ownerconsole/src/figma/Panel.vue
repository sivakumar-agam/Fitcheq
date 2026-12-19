<script setup lang="ts">
defineProps<{ title: string }>()
</script>

<template>
  <section class="rounded-2xl border border-edge bg-panel min-w-0 overflow-hidden group-data-[page=business]/workspace:bg-linear-to-b group-data-[page=business]/workspace:from-[#222225] group-data-[page=business]/workspace:to-[#1c1c1f] group-data-[page=business]/workspace:shadow-business-card">
    <header class="flex min-h-[62px] items-center justify-between gap-3 border-b border-edge px-4 py-2 group-data-[page=business]/workspace:bg-white/3 sm:px-5"><h3 class="text-base font-bold text-ink">{{ title }}</h3><slot name="action" /></header>
    <slot />
  </section>
</template>
