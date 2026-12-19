<script setup lang="ts">
import { skeleton } from '../lib/ui'

/** Loading placeholders shaped like what is about to appear. Announced once as busy; the pulse is decorative. */
withDefaults(defineProps<{ kind?: 'table' | 'list' | 'kpi' | 'cards' | 'detail' | 'form'; rows?: number; bare?: boolean }>(), { kind: 'list', rows: 5 })
</script>

<template>
  <div role="status" aria-busy="true" aria-label="Loading">
    <div v-if="kind === 'kpi'" class="grid gap-4 sm:grid-cols-2 xl:grid-cols-4"><div v-for="i in 4" :key="i" :class="`${skeleton} h-32`" /></div>
    <div v-else-if="kind === 'cards'" class="grid gap-4 md:grid-cols-2"><div v-for="i in rows" :key="i" :class="`${skeleton} h-56`" /></div>
    <div v-else-if="kind === 'detail'" class="space-y-4"><div :class="`${skeleton} h-28`" /><div class="grid gap-4 md:grid-cols-2"><div :class="`${skeleton} h-64`" /><div :class="`${skeleton} h-64`" /></div></div>
    <div v-else-if="kind === 'form'" :class="`${skeleton} space-y-3 p-5`"><div class="h-4 w-1/3 rounded bg-white/5" /><div v-for="i in rows" :key="i" class="h-11 rounded-lg bg-white/5" /></div>
    <div v-else :class="bare ? 'space-y-2' : 'space-y-2 rounded-2xl border border-edge bg-panel p-4'"><div v-for="i in rows" :key="i" class="flex animate-pulse items-center gap-3"><span class="size-9 rounded-[10px] bg-white/5" /><span class="flex-1 space-y-2"><span class="block h-3 rounded bg-white/5" :style="{ width: 30 + ((i * 17) % 30) + '%' }" /><span class="block h-2.5 rounded bg-white/5" :style="{ width: 18 + ((i * 11) % 20) + '%' }" /></span><span class="h-3 w-16 rounded bg-white/5" /></div></div>
  </div>
</template>
