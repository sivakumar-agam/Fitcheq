<script setup lang="ts">
import { computed, ref } from 'vue'
import { asDate, dateLabel, kg, offset } from './member-util'

/** The prototype's WeightChart: weigh-ins over time, a target line, a 30 day window and a selectable log. */
const props = defineProps<{ weights: { date: string; value: number }[]; target?: number; current?: number | null }>()
const period = ref<'All entries' | 'Last 30 days'>('All entries')
const selected = ref<string>()
const periods = ['All entries', 'Last 30 days'] as const

const latest = computed(() => props.weights[props.weights.length - 1])
const visible = computed(() => (period.value === 'All entries' ? props.weights : props.weights.filter((e) => e.date >= offset(latest.value.date, -29))))
const start = computed(() => visible.value[0])
const active = computed(() => visible.value.find((e) => e.date === selected.value) ?? latest.value)
const goal = computed(() => props.target)
const scale = computed(() => {
  const values = visible.value.map((e) => e.value)
  const min = Math.min(...values, goal.value ?? Infinity)
  const max = Math.max(...values, goal.value ?? -Infinity)
  const step = Math.max(1, Math.ceil((max - min + 2) / 4))
  const lo = Math.max(0, Math.floor((min - 1) / step) * step)
  const hi = Math.ceil((max + 1) / step) * step
  const axis = Array.from({ length: Math.round((hi - lo) / step) + 1 }, (_, i) => hi - i * step)
  return { lo, hi, axis }
})
const firstTime = computed(() => asDate(start.value.date).getTime())
const lastTime = computed(() => asDate(latest.value.date).getTime())
const x = (key: string) => (firstTime.value === lastTime.value ? 50 : 2 + ((asDate(key).getTime() - firstTime.value) / (lastTime.value - firstTime.value)) * 96)
const y = (value: number) => ((scale.value.hi - value) / (scale.value.hi - scale.value.lo)) * 100
const line = computed(() => visible.value.map((e) => `${x(e.date)},${y(e.value)}`).join(' '))
const change = computed(() => latest.value.value - start.value.value)
const difference = computed(() => (goal.value === undefined ? undefined : Math.round((latest.value.value - goal.value) * 10) / 10))
const shortDate = (date: string) => dateLabel(date, { day: 'numeric', month: 'short' })
const metrics = computed(() => [
  { label: 'Latest weight', main: kg(latest.value.value), detail: dateLabel(latest.value.date) },
  { label: 'Change in view', main: visible.value.length < 2 ? '—' : `${change.value > 0 ? '+' : change.value < 0 ? '−' : ''}${Math.abs(change.value).toFixed(1)} kg`, detail: visible.value.length < 2 ? 'Needs two weigh-ins' : `Since ${shortDate(start.value.date)}` },
  { label: 'Target weight', main: kg(goal.value), detail: difference.value === undefined ? 'No target set' : difference.value === 0 ? 'At target' : `${Math.abs(difference.value).toFixed(1)} kg ${difference.value > 0 ? 'above' : 'below'} target` },
])
function pick(value: (typeof periods)[number]) { period.value = value; selected.value = undefined }
</script>

<template>
  <div v-if="!weights.length" class="rounded-xl border border-dashed border-edge bg-canvas p-5">
    <p class="font-semibold">No weight history yet</p>
    <p class="mt-1 text-sm text-muted">{{ current != null ? `Current profile weight: ${kg(current)}. ` : '' }}Log a dated measurement to start the timeline.</p>
  </div>
  <div v-else class="@container space-y-4">
    <div class="flex flex-wrap items-center justify-between gap-2">
      <p class="text-sm text-muted">{{ dateLabel(start.date) }}{{ start.date !== latest.date ? ` – ${dateLabel(latest.date)}` : '' }}</p>
      <div role="group" aria-label="Weight history period" class="flex flex-wrap gap-1 rounded-xl border border-edge bg-canvas p-1">
        <button v-for="value in periods" :key="value" type="button" :aria-pressed="value === period" :title="value === 'Last 30 days' ? '30 days ending at the latest weigh-in' : undefined" :class="`min-h-11 rounded-lg px-3 text-sm font-semibold ${value === period ? 'bg-gold text-[#151105]' : 'text-muted hover:text-ink'}`" @click="pick(value)">{{ value }}</button>
      </div>
    </div>
    <dl class="grid gap-2 @lg:grid-cols-3">
      <div v-for="(m, index) in metrics" :key="m.label" :class="`rounded-xl border p-3.5 ${index === 0 ? 'border-gold/30 bg-[#2b2518]' : 'border-edge bg-canvas'}`">
        <dt class="text-sm font-medium text-muted">{{ m.label }}</dt>
        <dd :class="`mt-1 text-2xl font-extrabold tracking-tight tabular-nums ${index === 0 ? 'text-gold' : ''}`">{{ m.main }}</dd>
        <dd class="mt-1 text-sm text-muted">{{ m.detail }}</dd>
      </div>
    </dl>
    <div class="grid gap-3 @4xl:grid-cols-[minmax(0,1.8fr)_minmax(0,1fr)]">
      <figure class="min-w-0 rounded-xl border border-edge bg-[#171718] p-3.5 sm:p-4">
        <figcaption class="flex flex-wrap items-center justify-between gap-2"><span class="text-sm font-bold">Weight over time</span><span class="text-sm text-muted">Kilograms</span></figcaption>
        <div class="relative mt-5 h-40 sm:h-48" aria-hidden="true">
          <div v-for="value in scale.axis" :key="value" class="absolute inset-x-0 flex -translate-y-1/2 items-center gap-2" :style="{ top: `${y(value)}%` }"><span class="w-7 text-right text-xs text-muted">{{ value }}</span><span class="h-px flex-1 bg-edge" /></div>
          <div class="absolute inset-y-0 right-1 left-9">
            <svg viewBox="0 0 100 100" preserveAspectRatio="none" class="absolute inset-0 size-full">
              <polygon v-if="visible.length > 1" :points="`${x(start.date)},100 ${line} ${x(latest.date)},100`" class="fill-gold/10" />
              <line v-if="goal !== undefined" x1="0" x2="100" :y1="y(goal)" :y2="y(goal)" vector-effect="non-scaling-stroke" stroke-dasharray="5 5" class="stroke-muted" />
              <polyline v-if="visible.length > 1" :points="line" fill="none" vector-effect="non-scaling-stroke" stroke-width="2.5" stroke-linejoin="round" class="stroke-gold" />
              <line :x1="x(active.date)" :x2="x(active.date)" :y1="y(active.value)" y2="100" vector-effect="non-scaling-stroke" stroke-dasharray="3 4" class="stroke-gold/65" />
            </svg>
            <span v-for="entry in visible" :key="entry.date" :class="`absolute -translate-1/2 rounded-full ${entry === active ? 'size-3 border-2 border-canvas bg-gold ring-1 ring-gold' : 'size-2 border border-gold bg-canvas'}`" :style="{ left: `${x(entry.date)}%`, top: `${y(entry.value)}%` }" />
          </div>
        </div>
        <div aria-hidden="true" class="mt-3 ml-9 flex justify-between gap-2 text-xs text-muted"><span>{{ shortDate(start.date) }}</span><span v-if="start.date !== latest.date">{{ shortDate(latest.date) }}</span></div>
        <div class="mt-4 flex flex-wrap gap-x-4 gap-y-1 border-t border-edge pt-3 text-sm text-muted"><span class="flex items-center gap-2"><span class="h-0.5 w-4 bg-gold" />Weigh-ins</span><span v-if="goal !== undefined" class="flex items-center gap-2"><span class="w-4 border-t border-dashed border-muted" />Target · {{ kg(goal) }}</span></div>
      </figure>
      <section aria-label="Weight log" class="min-w-0 rounded-xl border border-edge bg-canvas p-3.5 sm:p-4">
        <div class="flex flex-wrap items-center justify-between gap-2"><h3 class="text-sm font-bold">Weight log</h3><p class="text-sm text-muted">{{ visible.length }} {{ visible.length === 1 ? 'entry' : 'entries' }}</p></div>
        <div role="status" class="mt-3 flex flex-wrap items-center justify-between gap-2 rounded-lg border border-gold/25 bg-gold/10 px-3 py-2 text-sm"><time class="text-ink">{{ dateLabel(active.date) }}</time><strong class="text-gold tabular-nums">{{ kg(active.value) }}</strong></div>
        <ul class="mt-2 max-h-52 space-y-1 overflow-y-auto p-1">
          <li v-for="entry in visible.slice().reverse()" :key="entry.date"><button type="button" :aria-pressed="entry.date === active.date" :class="`flex min-h-11 w-full flex-wrap items-center justify-between gap-x-2 rounded-lg border px-2.5 text-left text-sm ${entry.date === active.date ? 'border-gold/35 bg-gold/5 text-gold' : 'border-transparent text-muted hover:bg-panel hover:text-ink'}`" @click="selected = entry.date"><time :datetime="entry.date">{{ dateLabel(entry.date) }}</time><strong class="tabular-nums">{{ kg(entry.value) }}</strong></button></li>
        </ul>
      </section>
    </div>
    <p v-if="period === 'Last 30 days'" class="text-sm text-muted">The 30-day window ends at the latest logged weight.</p>
  </div>
</template>
