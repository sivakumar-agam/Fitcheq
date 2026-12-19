<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Dialog from '../figma/Dialog.vue'
import Icon from '../figma/Icon.vue'
import type { IconName } from '../figma/paths'
import { avatar, kg, sinceLabel } from '../figma/member-util'
import { button } from '../figma/tokens'
import RemindDialog from '../components/RemindDialog.vue'
import { api, can } from '../lib/api'
import { useLoad } from '../lib/useLoad'

type Status = 'At risk' | 'Needs attention' | 'On track' | 'Getting started'
const route = useRoute()
const router = useRouter()
const qDays = Number(route.query.days)
const period = ref([7, 14, 30].includes(qDays) ? qDays : 14)
const trainer = ref(typeof route.query.trainer === 'string' && route.query.trainer ? route.query.trainer : 'all')
const status = ref<Status | 'all'>('all')
const query = ref('')
const remind = ref<any>(null)
const detail = ref<any>(null)

const icons: Record<Status, IconName> = { 'On track': 'check', 'Needs attention': 'clock', 'At risk': 'alert', 'Getting started': 'plus' }
const progressGrid = '@5xl:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)_minmax(0,1fr)_minmax(0,.7fr)_44px]'
const coachingControl = 'min-h-11 rounded-lg border px-3 text-sm font-semibold transition-colors'
const coachingSelected = 'border-[#665323] bg-[#332a17] text-gold'
const coachingIdle = 'border-transparent text-muted hover:bg-panel hover:text-ink'

const { data, loading, error, reload } = useLoad(() => api('/coaching/clients', { query: { days: period.value, trainerId: trainer.value !== 'all' && trainer.value !== 'unassigned' ? trainer.value : undefined, unassigned: trainer.value === 'unassigned' ? 'true' : undefined } }))
const { data: staff } = useLoad(async () => (can.seeAllTrainers() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
watch([period, trainer], reload)

const scope = computed<any[]>(() => data.value?.clients ?? [])
const visible = computed(() => scope.value.filter((c) => (status.value === 'all' || c.coachingLabel === status.value) && c.name.toLowerCase().includes(query.value.trim().toLowerCase())))
const count = (s: Status) => scope.value.filter((c) => c.coachingLabel === s).length
const categories: Status[] = ['At risk', 'Needs attention', 'On track', 'Getting started']
const adherence = computed(() => [
  { label: 'Workouts done', value: (data.value?.adherence?.workoutsDone ?? undefined) as number | undefined },
  { label: 'Meals had', value: (data.value?.adherence?.mealsHad ?? undefined) as number | undefined },
])
const trainerName = computed(() => (trainer.value === 'all' ? '' : trainer.value === 'unassigned' ? 'Unassigned' : staff.value?.find((t: any) => t.id === trainer.value)?.name ?? ''))

/** Fields the roster shows, read from the client row. */
function view(c: any) {
  return {
    workouts: c.workoutsPlanned ? `${c.workoutsDone}/${c.workoutsPlanned}` : null,
    target: c.target ? { percent: c.target.percent as number, remaining: c.target.remainingKg as number | null } : null,
    goal: c.goal as string | undefined,
    weightChange: c.weightChangeKg as number | null | undefined,
    next: (c.nextDays?.label ?? null) as string | null,
    last: c.lastWorkoutDaysAgo === null || c.lastWorkoutDaysAgo === undefined ? 'No workout yet' : sinceLabel(c.lastWorkoutOn),
  }
}
const signed = (n: number | null | undefined) => (n === null || n === undefined ? '—' : `${n > 0 ? '+' : n < 0 ? '−' : ''}${Math.abs(n).toFixed(1)} kg`)
const mustRemind = (c: any) => c.status === 'at_risk' || c.status === 'away'
function resetFilters() { trainer.value = 'all'; status.value = 'all'; query.value = '' }
function openMember(c: any) { detail.value = null; void router.push(`/members/${c.id}`) }
function startRemind(c: any) { detail.value = null; remind.value = { id: c.id, name: c.name, phone: c.phone, daysAway: c.daysAway } }
const select = 'min-h-11 max-w-full rounded-lg border border-edge bg-[#19191b] px-3 text-sm text-ink'
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="flex flex-wrap items-end justify-between gap-5 pt-2 pb-1">
      <div>
        <p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="line" :size="18" /> Coaching overview</p>
        <h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">{{ can.seeAllTrainers() ? 'Client performance' : 'My clients' }}</h1>
        <p class="mt-2 text-sm text-muted">Review client activity, goal progress, and upcoming workouts.{{ trainerName ? ` Showing ${trainerName}'s clients.` : '' }}</p>
      </div>
      <div class="flex max-w-full flex-wrap items-center gap-3">
        <label v-if="can.seeAllTrainers()" class="flex max-w-full min-w-0 items-center"><span class="sr-only">Filter by trainer</span>
          <select v-model="trainer" :class="select"><option value="all">All trainers</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option><option value="unassigned">Unassigned</option></select>
        </label>
        <div role="group" aria-label="Reporting period" class="flex flex-wrap gap-1 rounded-xl border border-edge bg-[#19191b] p-1">
          <button v-for="days in [7, 14, 30]" :key="days" type="button" :aria-pressed="period === days" :class="`${coachingControl} ${period === days ? 'border-gold bg-gold text-canvas' : coachingIdle}`" @click="period = days">{{ days }} days</button>
        </div>
      </div>
    </header>

    <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm text-gold">{{ error }}</p>

    <template v-if="loading && !data">
      <div class="grid gap-4 @4xl:grid-cols-[1.4fr_1fr]"><div class="h-44 animate-pulse rounded-2xl bg-white/5" /><div class="h-44 animate-pulse rounded-2xl bg-white/5" /></div>
      <div class="h-96 animate-pulse rounded-2xl bg-white/5" />
    </template>
    <template v-else-if="data">
      <div class="grid gap-4 @4xl:grid-cols-[1.4fr_1fr]">
        <section class="relative isolate overflow-hidden rounded-2xl border border-edge bg-linear-to-br from-[#2a2417] via-[#1f1e1b] to-[#19191b] p-4 shadow-business-card sm:p-5">
          <svg aria-hidden="true" viewBox="0 0 240 130" fill="none" stroke="currentColor" class="pointer-events-none absolute right-0 -top-10 -z-10 w-60 text-gold/15"><path v-for="y in [0, 18, 36, 54]" :key="y" :transform="`translate(0 ${y})`" d="M0 94h64l31-24h55l50-49h40" /></svg>
          <header class="mb-4 flex flex-wrap items-start justify-between gap-2"><div><h2 class="text-lg font-bold tracking-tight">Coaching status</h2><p class="mt-1 text-sm text-muted">Select a status to focus the roster.</p></div><span class="rounded-md border border-edge bg-canvas px-2.5 py-1 text-xs font-semibold text-ink">{{ scope.length }} {{ scope.length === 1 ? 'client' : 'clients' }}</span></header>
          <div role="group" aria-label="Filter roster by coaching status" class="grid grid-cols-2 gap-2.5 @2xl:grid-cols-4">
            <button v-for="category in categories" :key="category" type="button" :aria-pressed="status === category" :class="`min-w-0 rounded-xl border p-3 text-left transition-colors ${status === category ? coachingSelected : 'border-edge bg-[#19191b] hover:border-[#665323]'}`" @click="status = status === category ? 'all' : category">
              <span class="flex flex-wrap items-center justify-between gap-1"><span :class="`text-2xl font-bold tabular-nums ${category === 'At risk' ? 'text-gold' : 'text-ink'}`">{{ count(category) }}</span><span class="text-gold"><Icon :name="icons[category]" :size="16" /></span></span><span class="mt-1 block text-sm font-medium text-ink">{{ category }}</span>
            </button>
          </div>
        </section>
        <section class="rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5">
          <h2 class="text-lg font-bold tracking-tight">Adherence</h2><p class="mt-1 text-sm text-muted">Average across clients with recorded activity</p>
          <dl class="mt-3 space-y-3">
            <div v-for="metric in adherence" :key="metric.label"><div class="mb-1.5 flex items-center justify-between gap-2 text-sm"><dt class="text-ink">{{ metric.label }}</dt><dd class="font-bold text-gold tabular-nums">{{ metric.value === undefined ? '—' : `${metric.value}%` }}</dd></div><span aria-hidden="true" class="block h-1.5 overflow-hidden rounded-full bg-[#3a3831]"><span class="block h-full rounded-full bg-gold" :style="{ width: `${metric.value ?? 0}%` }" /></span></div>
          </dl>
        </section>
      </div>

      <section aria-labelledby="client-roster-heading" class="rounded-2xl border border-edge bg-[#19191b] shadow-business-card">
        <header class="flex flex-wrap items-center justify-between gap-3 border-b border-edge px-4 py-4 sm:px-5">
          <div><h2 id="client-roster-heading" class="text-lg font-bold tracking-tight">Client roster</h2><p class="mt-1 text-sm text-muted" role="status">{{ visible.length }} of {{ scope.length }} shown · {{ status === 'all' ? 'All clients' : status }}</p></div>
          <div class="flex max-w-full flex-wrap items-center gap-2">
            <button v-if="status !== 'all'" type="button" :class="`${button} text-gold`" @click="status = 'all'"><Icon name="close" :size="16" />Clear status</button>
            <label class="flex min-h-11 w-full items-center gap-2 rounded-lg border border-edge bg-canvas px-3 text-gold focus-within:ring-2 focus-within:ring-gold sm:w-60"><Icon name="search" :size="17" /><span class="sr-only">Search clients</span><input v-model="query" type="search" placeholder="Search clients" class="w-full min-w-0 bg-transparent text-sm text-ink placeholder:text-muted focus-visible:outline-none" /></label>
          </div>
        </header>
        <div aria-hidden="true" :class="`hidden gap-4 border-b border-edge bg-panel px-5 py-3 text-sm font-semibold text-muted @5xl:grid ${progressGrid}`"><span>Client &amp; status</span><span>Activity · {{ period }} days</span><span>Goal progress</span><span>Next 3 days</span><span /></div>
        <ul v-if="visible.length" class="divide-y divide-edge">
          <li v-for="c in visible" :key="c.id" :class="`grid grid-cols-[minmax(0,1fr)_44px] items-center gap-x-3 gap-y-3 px-4 py-3.5 hover:bg-[#202022] sm:px-5 @5xl:gap-4 ${progressGrid}`">
            <div class="flex min-w-0 items-center gap-3">
              <span aria-hidden="true" class="grid size-10 shrink-0 place-items-center rounded-xl border border-[#514527] bg-[#302819] text-sm font-bold text-gold">{{ avatar(c.name) }}</span>
              <div class="min-w-0 break-words">
                <p class="text-sm font-bold">{{ c.name }}</p><p class="mt-0.5 text-sm text-muted">{{ c.trainerName ?? 'Unassigned' }}{{ view(c).goal ? ` · ${view(c).goal}` : '' }}</p>
                <div class="mt-1.5"><span :class="`inline-flex max-w-full items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${c.coachingLabel === 'At risk' || c.coachingLabel === 'Needs attention' ? coachingSelected : 'border-edge bg-panel text-ink'}`"><Icon :name="icons[c.coachingLabel as Status]" :size="14" />{{ c.coachingLabel }}</span></div>
              </div>
            </div>
            <div class="col-span-2 grid gap-3 min-[480px]:grid-cols-3 @5xl:contents">
              <div class="text-sm"><p class="font-semibold text-muted @5xl:hidden">Activity · {{ period }} days</p><p class="font-semibold">{{ view(c).workouts ?? '—' }} workouts{{ c.workoutPercent !== null ? ` · ${c.workoutPercent}%` : '' }}</p><p class="mt-0.5 text-muted">Meals: {{ c.mealPercent !== null ? `${c.mealPercent}%` : '—' }}</p><p class="mt-0.5 text-muted">Last: {{ view(c).last }}</p></div>
              <div class="text-sm"><p class="font-semibold text-muted @5xl:hidden">Goal progress</p><p class="font-semibold">{{ view(c).target ? `${view(c).target!.percent}%${view(c).target!.remaining != null ? ` · ${kg(view(c).target!.remaining)} to go` : ''}` : '—' }}</p><div v-if="view(c).target" class="mt-1.5 w-24 max-w-full"><span aria-hidden="true" class="block h-1.5 overflow-hidden rounded-full bg-[#3a3831]"><span class="block h-full rounded-full bg-gold" :style="{ width: `${view(c).target!.percent}%` }" /></span></div><p class="mt-1 text-muted">Weight change: {{ signed(view(c).weightChange) }}</p></div>
              <div class="text-sm"><p class="mb-1 font-semibold text-muted @5xl:hidden">Next 3 days</p><span :class="`inline-flex items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${view(c).next === 'Planned' ? coachingSelected : 'border-edge bg-panel text-muted'}`"><Icon name="calendar" :size="14" />{{ view(c).next ?? '—' }}</span></div>
            </div>
            <button type="button" :aria-label="`View performance for ${c.name}`" :class="`${button} col-start-2 row-start-1 size-11 px-0 text-gold @5xl:col-start-5`" @click="detail = c"><Icon name="right" :size="17" /></button>
          </li>
        </ul>
        <div v-else class="p-8 text-center">
          <p class="font-semibold">{{ scope.length ? 'No matching clients' : 'No clients to show yet' }}</p>
          <p class="mt-1 text-sm text-muted">{{ scope.length ? 'Try another trainer, name, or coaching status.' : 'Clients appear here once members are assigned to a trainer.' }}</p>
          <button v-if="scope.length || trainer !== 'all'" type="button" :class="`${button} mt-3`" @click="resetFilters">Reset filters</button>
        </div>
        <p class="border-t border-edge px-4 py-3 text-sm leading-6 text-muted"><strong class="font-semibold text-ink">On track:</strong> At least 70% of workouts and meals, with a workout in the last 2 days. <strong class="font-semibold text-ink">At risk:</strong> No workout for 5 or more days, or under 40% of workouts completed.</p>
      </section>
    </template>
  </div>

  <Dialog v-if="detail" :title="detail.name" @close="detail = null">
    <div class="space-y-4">
      <div class="flex flex-wrap items-center gap-2">
        <span :class="`inline-flex max-w-full items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${detail.coachingLabel === 'At risk' || detail.coachingLabel === 'Needs attention' ? coachingSelected : 'border-edge bg-panel text-ink'}`"><Icon :name="icons[detail.coachingLabel as Status]" :size="14" />{{ detail.coachingLabel }}</span>
        <p class="text-sm text-muted">{{ detail.trainerName ?? 'Unassigned' }}{{ view(detail).goal ? ` · ${view(detail).goal}` : '' }}</p>
      </div>
      <dl class="divide-y divide-edge rounded-xl border border-edge bg-canvas px-3">
        <div v-for="[l, v] in [['Last workout', view(detail).last], [`Workouts · ${period} days`, view(detail).workouts ?? '—'], [`Meals · ${period} days`, detail.mealPercent !== null ? `${detail.mealPercent}%` : '—'], [`Weight change · ${period} days`, signed(view(detail).weightChange)], ['To target', view(detail).target ? `${view(detail).target!.percent}%${view(detail).target!.remaining != null ? ` · ${kg(view(detail).target!.remaining)} to go` : ''}` : '—'], ['Next 3 days', view(detail).next ?? '—']]" :key="l" class="flex min-h-11 flex-wrap items-center justify-between gap-x-3 gap-y-1 py-2 text-sm"><dt class="text-muted">{{ l }}</dt><dd>{{ v }}</dd></div>
      </dl>
      <div class="flex flex-wrap gap-2">
        <button type="button" :class="`${button} text-gold`" @click="openMember(detail)">Open member<Icon name="right" :size="15" /></button>
        <button v-if="can.coach() && can.writable() && mustRemind(detail)" type="button" :class="`${button} text-gold`" :aria-label="`Remind ${detail.name} about workouts`" @click="startRemind(detail)"><Icon name="chat" :size="15" />Remind</button>
      </div>
    </div>
  </Dialog>
  <RemindDialog :client="remind" @close="remind = null" @sent="reload" />
</template>
