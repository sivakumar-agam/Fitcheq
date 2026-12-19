<script setup lang="ts">
defineProps<{ label: string; wide?: boolean }>()
</script>
<template><label :class="`block min-w-0 text-sm font-medium text-ink${wide ? ' sm:col-span-2' : ''}`">{{ label }}<slot /></label></template>
