<script setup lang="ts">
import { computed, ref } from 'vue'
import Panel from './Panel.vue'
import { money } from './tokens'

/** The prototype's "Fees collected" panel: 3/6 month switch, month selection and month-over-month change. Values are rupees. */
const props = defineProps<{ months: { key: string; month: string; year: number; value: number; previous: number | null; percent: number | null }[] }>()
const range = ref<3 | 6>(6)
const picked = ref('')
const visible = computed(() => props.months.slice(-range.value))
const selected = computed(() => visible.value.find((e) => e.key === picked.value) ?? visible.value[visible.value.length - 1])
const total = computed(() => visible.value.reduce((sum, e) => sum + e.value, 0))
const previous = computed(() => {
  const p = selected.value.previous
  if (p == null) return undefined
  const [y, m] = selected.value.key.split('-').map(Number)
  return { value: p, month: new Date(y, m - 2, 1).toLocaleDateString('en-US', { month: 'short' }) }
})
const change = computed(() => (previous.value ? selected.value.value - previous.value.value : undefined))
const rate = computed(() => selected.value.percent ?? undefined)
const max = computed(() => Math.max(...visible.value.map((e) => e.value)))
const tickStep = computed(() => Math.max(5000, Math.ceil(max.value / 15000) * 5000))
const axis = computed(() => [3, 2, 1, 0].map((i) => i * tickStep.value))
const tick = (value: number) => (value ? `${value / 1000}k` : '0')
const span = computed(() => {
  const first = visible.value[0], last = visible.value[visible.value.length - 1]
  return first.year === last.year ? `${first.month}–${last.month} ${last.year}` : `${first.month} ${first.year}–${last.month} ${last.year}`
})
</script>

<template>
  <Panel title="Fees collected">
    <template #action>
      <div role="group" aria-label="Collection period" class="flex flex-wrap gap-1 rounded-xl border border-edge bg-canvas p-1">
        <button v-for="period in ([3, 6] as const)" :key="period" type="button" :aria-pressed="range === period" :class="`min-h-11 rounded-lg px-2.5 text-sm font-semibold ${range === period ? 'bg-gold text-[#171207]' : 'text-muted hover:text-ink'}`" @click="range = period">{{ period }} mo</button>
      </div>
    </template>
    <div class="@container p-4 sm:p-5">
      <div class="mb-4 flex flex-wrap items-end justify-between gap-3">
        <div><p class="text-sm font-medium text-muted">Total collected · {{ span }}</p><p class="mt-1 text-3xl font-extrabold tracking-tight text-ink tabular-nums">{{ money(total) }}</p></div>
        <p class="rounded-lg border border-edge bg-canvas px-3 py-2 text-sm text-muted">Monthly average <strong class="ml-1 text-ink tabular-nums">{{ money(Math.round(total / visible.length)) }}</strong></p>
      </div>
      <div class="grid gap-3 @xl:grid-cols-[minmax(0,1fr)_minmax(10rem,.43fr)]">
        <div class="min-w-0 rounded-xl border border-edge bg-[#171718] p-2.5 sm:p-3.5">
          <h4 class="mb-3 text-sm font-semibold">Monthly collections</h4>
          <div class="relative">
            <div aria-hidden="true" class="pointer-events-none absolute inset-x-0 top-0 flex h-32 flex-col justify-between">
              <div v-for="(value, index) in axis" :key="index" :class="`absolute inset-x-0 flex -translate-y-1/2 items-center gap-2 ${index === 0 ? 'top-0' : index === 1 ? 'top-1/3' : index === 2 ? 'top-2/3' : 'top-full'}`"><span class="w-9 text-right text-xs text-muted">{{ tick(value) }}</span><span class="h-px flex-1 bg-edge" /></div>
            </div>
            <div class="relative ml-10 grid gap-0.5 sm:gap-1" :style="{ gridTemplateColumns: `repeat(${visible.length}, minmax(0, 1fr))` }">
              <div v-for="entry in visible" :key="entry.key" :class="`group relative flex min-w-0 flex-col items-center rounded-lg text-sm font-semibold ${selected.key === entry.key ? 'bg-gold/5 text-gold' : 'text-muted @md:hover:bg-white/5 @md:hover:text-ink'}`">
                <span aria-hidden="true" class="flex h-32 w-full items-end justify-center"><span :class="`w-[68%] max-w-12 rounded-t-sm ${selected.key === entry.key ? 'bg-linear-to-t from-[#aa7c17] to-gold' : entry.value > 0 ? 'bg-[#777365] group-hover:bg-[#9e9170]' : 'bg-[#504e47]'}`" :style="{ height: entry.value ? `${Math.min(100, (entry.value / axis[0]) * 100)}%` : '3px' }" /></span>
                <span aria-hidden="true" class="flex min-h-9 items-center text-xs sm:text-sm">{{ entry.month }}</span>
                <button type="button" :aria-label="`${entry.month} ${entry.year}: ${money(entry.value)}`" :aria-pressed="selected.key === entry.key" class="absolute inset-0 hidden rounded-lg @md:block" @click="picked = entry.key" />
              </div>
            </div>
          </div>
          <label class="mt-1 block text-sm text-muted @md:hidden">View month<select :value="selected.key" class="mt-1.5 block min-h-11 w-full rounded-lg border border-edge bg-canvas px-2 text-sm text-ink" @change="picked = ($event.target as HTMLSelectElement).value"><option v-for="entry in visible" :key="entry.key" :value="entry.key">{{ entry.month }} · {{ money(entry.value) }}</option></select></label>
        </div>
        <div role="status" class="flex min-w-0 flex-col justify-center gap-2 rounded-xl border border-gold/25 bg-linear-to-br from-[#2c2517] to-[#1c1b18] p-3.5">
          <p class="text-sm font-semibold text-gold">{{ selected.month }} {{ selected.year }}</p>
          <p class="text-2xl font-extrabold tabular-nums">{{ money(selected.value) }}</p>
          <p class="text-sm text-muted">{{ selected.value === 0 ? 'No fees recorded' : selected.value === max ? 'Highest in this period' : 'Fees received' }}</p>
          <div class="border-t border-gold/20 pt-2 text-sm text-muted">
            <template v-if="change !== undefined && previous && change !== 0"><strong class="text-ink">{{ change > 0 ? '+' : '−' }}{{ money(Math.abs(change)) }}{{ rate !== undefined ? ` (${rate > 0 ? '+' : ''}${rate}%)` : previous.value === 0 ? ' (new)' : '' }}</strong> vs {{ previous.month }}</template>
            <template v-else-if="change === 0 && previous">Unchanged from {{ previous.month }}</template>
            <template v-else>No prior month in this snapshot</template>
          </div>
        </div>
      </div>
    </div>
  </Panel>
</template>
