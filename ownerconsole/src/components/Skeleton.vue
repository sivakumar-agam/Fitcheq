<script setup lang="ts">
/** Loading placeholders shaped like what is about to appear. Announced once as busy; the shimmer is decorative. */
withDefaults(defineProps<{ kind?: 'table' | 'list' | 'kpi' | 'cards' | 'detail' | 'form'; rows?: number; bare?: boolean }>(), { kind: 'list', rows: 5 })
</script>

<template>
  <div class="sk" :class="[`sk-${kind}`, { card: !bare && (kind === 'table' || kind === 'list' || kind === 'form'), flush: !bare && (kind === 'table' || kind === 'list') }]" role="status" aria-busy="true" aria-label="Loading">
    <template v-if="kind === 'kpi'"><div v-for="i in 4" :key="i" class="skeleton tile"></div></template>
    <template v-else-if="kind === 'cards'"><div v-for="i in rows" :key="i" class="skeleton block"></div></template>
    <template v-else-if="kind === 'detail'">
      <div class="skeleton" style="height: 64px; border-radius: 14px"></div>
      <div class="sk-two"><div class="skeleton block"></div><div class="skeleton block"></div></div>
    </template>
    <template v-else-if="kind === 'form'">
      <div class="skeleton" style="width: 30%; height: 18px"></div>
      <div v-for="i in rows" :key="i" class="skeleton" style="height: 38px"></div>
    </template>
    <template v-else>
      <div v-if="kind === 'table'" class="sk-row sk-headrow"><span class="skeleton" style="width: 18%"></span><span class="skeleton" style="width: 12%"></span><span class="skeleton" style="width: 14%"></span></div>
      <div v-for="i in rows" :key="i" class="sk-row">
        <span class="skeleton sk-dot"></span>
        <span class="sk-lines"><span class="skeleton" :style="{ width: 30 + ((i * 17) % 30) + '%' }"></span><span class="skeleton" :style="{ width: 18 + ((i * 11) % 20) + '%', height: '10px' }"></span></span>
        <span class="skeleton" style="width: 64px"></span>
      </div>
    </template>
  </div>
</template>
