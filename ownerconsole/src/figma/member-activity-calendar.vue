<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { api } from '../lib/api'
import MIcon from './MIcon.vue'
import { asDate, dateKey, dateLabel, offset, todayKey } from './member-util'
import { button } from './tokens'

/** The prototype's ActivityCalendar: workouts done, meals had and plans saved, month by month, read from the member's plan and marks. */
const props = defineProps<{ memberId: string; refresh?: number }>()
const selected = ref(todayKey())
const month = ref(`${selected.value.slice(0, 7)}-01`)
const days = ref(new Map<string, { workout: boolean; meal: boolean; planned: boolean; title: string; meals: number }>())
const failed = ref('')
const start = computed(() => offset(month.value, -((asDate(month.value).getUTCDay() + 6) % 7)))
const grid = computed(() => Array.from({ length: 42 }, (_, i) => offset(start.value, i)))

async function load() {
  failed.value = ''
  try {
    const r = await api(`/members/${props.memberId}/plan`, { query: { from: grid.value[0], to: grid.value[41] } })
    days.value = new Map(r.days.map((d: any) => [d.date, {
      workout: d.workout?.status === 'done', meal: d.meals.some((m: any) => m.status === 'had'),
      planned: !!d.workout || d.meals.length > 0, title: d.workout?.title ?? '', meals: d.meals.length,
    }]))
  } catch (e) { failed.value = e instanceof Error ? e.message : 'Could not load activity' }
}
watch([month, () => props.refresh], load, { immediate: true })
function shift(delta: number) { const next = asDate(month.value); next.setUTCMonth(next.getUTCMonth() + delta); month.value = dateKey(next); selected.value = dateKey(next) }
const info = (key: string) => days.value.get(key)
const summary = computed(() => {
  const d = info(selected.value)
  return [d?.workout && 'Workout done', d?.meal && 'Meals logged', d?.title, d && d.meals > 0 && `${d.meals} meals planned`].filter(Boolean).join(' · ') || 'No activity or plan recorded.'
})
</script>

<template>
  <div class="space-y-4">
    <div class="flex items-center justify-between gap-1">
      <button type="button" :class="`${button} size-11 px-0`" aria-label="Previous month" @click="shift(-1)"><MIcon name="back" /></button>
      <p class="text-center text-sm font-bold">{{ dateLabel(month, { month: 'long', year: 'numeric' }) }}</p>
      <button type="button" :class="`${button} size-11 px-0`" aria-label="Next month" @click="shift(1)"><MIcon name="next" /></button>
    </div>
    <p v-if="failed" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ failed }}</p>
    <div class="grid grid-cols-7 gap-y-1">
      <span v-for="day in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']" :key="day" class="pb-1 text-center text-xs font-semibold text-muted">{{ day }}</span>
      <button v-for="key in grid" :key="key" type="button" :aria-pressed="selected === key" :aria-label="`${dateLabel(key)}${info(key)?.workout ? ', workout done' : ''}${info(key)?.meal ? ', meals had' : ''}${info(key)?.planned ? ', plan saved' : ''}`" :class="`flex min-h-11 flex-col items-center justify-center rounded-lg border text-sm tabular-nums ${selected === key ? 'border-gold/50 bg-gold/10 text-gold' : key.slice(0, 7) === month.slice(0, 7) ? 'border-transparent hover:bg-canvas' : 'border-transparent text-muted hover:bg-canvas'}`" @click="selected = key">
        <span>{{ asDate(key).getUTCDate() }}</span>
        <span aria-hidden="true" class="flex h-2 items-center gap-0.5"><span v-if="info(key)?.workout" class="size-1.5 rounded-full bg-gold" /><span v-if="info(key)?.meal" class="size-1.5 border border-ink" /><span v-if="info(key)?.planned" class="size-1.5 rounded-full border border-gold" /></span>
      </button>
    </div>
    <p class="text-sm text-muted"><span class="text-gold">●</span> Workout done · □ Meals had · <span class="text-gold">○</span> Plan saved</p>
    <div class="rounded-xl border border-edge bg-canvas p-3 text-sm" aria-live="polite"><p class="font-bold">{{ dateLabel(selected, { weekday: 'long', day: 'numeric', month: 'short' }) }}</p><p class="mt-1 text-muted">{{ summary }}</p></div>
  </div>
</template>
