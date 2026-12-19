<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { RouterLink, useRouter } from 'vue-router'
import Icon from '../figma/Icon.vue'
import { button } from '../figma/tokens'
import { avatar, coachingControl, coachingIdle, coachingSelected, errorNotice, skeleton } from '../figma/trainer-ui'
import { scoreWeights } from '../figma/trainer-score-weights'
import { api, can } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const router = useRouter()
const days = ref(14)
const selected = ref(0)
const { data, loading, error, reload } = useLoad(() => api<any>('/coaching/trainers', { query: { days: days.value } }))
watch(days, reload)
const trainers = computed<any[]>(() => data.value?.trainers ?? [])
const trainer = computed(() => trainers.value[Math.min(selected.value, trainers.value.length - 1)])
const pct = (n: number | null | undefined) => (n === null || n === undefined ? '–' : `${n}%`)
const planned = (d: string | null) => {
  if (!d) return 'No plans yet'
  const diff = Math.round((new Date(d + 'T00:00:00').getTime() - new Date(new Date().toDateString()).getTime()) / 86_400_000)
  return diff < 0 ? `Plans ended ${-diff} day${diff === -1 ? '' : 's'} ago` : diff === 0 ? 'Plans run to today' : `Plans run ${diff} day${diff === 1 ? '' : 's'} ahead`
}
const groups = computed(() => {
  const t = trainer.value
  if (!t) return []
  return [
    { title: 'Planning & follow-up', items: [
      { label: 'Plans ready, next 3 days', value: pct(t.components.plansReady) },
      { label: 'Away clients reminded', value: `${t.awayClientsReminded} of ${t.awayClients}` },
      { label: 'Reminders sent', value: String(t.remindersSent) },
    ] },
    { title: 'Client outcomes', items: [
      { label: 'Client workouts done', value: pct(t.components.workoutsDone) },
      { label: 'Client meals had', value: pct(t.components.mealsHad) },
      { label: 'Average progress to target', value: pct(t.avgProgressPercent) },
    ] },
  ]
})
const seeClients = (id: string) => router.push({ path: '/clients', query: { trainer: id, days: String(days.value) } })
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1a1a1b] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 400 160" fill="none" stroke="currentColor" class="pointer-events-none absolute -right-8 -bottom-12 -z-10 w-[400px] text-gold/20">
        <path v-for="y in [0, 21, 42, 63]" :key="y" :transform="`translate(0 ${y})`" d="M0 98h96l45-38h96l52-53h111" />
      </svg>
      <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="bars" :size="18" /> Coaching team</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">{{ can.seeAllTrainers() ? 'Trainer performance' : 'My score' }}</h1><p class="mt-2 text-sm leading-6 text-muted">Compare trainer follow-up, planning, and client progress.</p></div>
      <div role="group" aria-label="Reporting period" class="flex max-w-full flex-wrap gap-1 rounded-xl border border-edge bg-canvas p-1">
        <button v-for="d in [7, 14, 30]" :key="d" type="button" :aria-pressed="days === d" :class="`${coachingControl} ${days === d ? 'border-gold bg-gold text-canvas' : coachingIdle}`" @click="days = d">{{ d }} days</button>
      </div>
    </header>

    <p v-if="error" role="alert" :class="errorNotice">{{ error }}</p>
    <div v-else-if="loading && !data" class="grid gap-4 @4xl:grid-cols-[minmax(0,2fr)_minmax(0,3fr)]"><div :class="`${skeleton} h-72`" /><div :class="`${skeleton} h-72`" /></div>
    <template v-else-if="data">
      <section v-if="!trainers.length" class="rounded-2xl border border-edge bg-[#19191b] p-8 text-center shadow-business-card"><h2 class="font-bold">There are no active trainers yet</h2><p class="mt-1 text-sm text-muted">Scores appear here once a trainer has clients to follow up with.</p></section>
      <div v-else class="grid gap-4 @4xl:grid-cols-[minmax(0,2fr)_minmax(0,3fr)]">
        <section class="min-w-0 rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5" aria-labelledby="trainer-ranking">
          <header class="mb-4"><h2 id="trainer-ranking" class="text-lg font-bold tracking-tight">Trainer ranking</h2><p class="mt-1 text-sm text-muted">Follow-up scores out of 100 · {{ days }}-day snapshot</p></header>
          <ol class="space-y-2.5"><li v-for="(item, i) in trainers" :key="item.id">
            <button type="button" :aria-pressed="selected === i" :class="`grid w-full grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 gap-y-2 rounded-xl border p-3 text-left transition-colors ${selected === i ? coachingSelected : 'border-edge bg-canvas hover:border-[#665323]'}`" @click="selected = i">
              <span class="grid size-8 place-items-center rounded-lg border border-edge bg-[#202022] text-sm font-semibold text-ink" :aria-label="`Rank ${i + 1}`">{{ i + 1 }}</span>
              <span class="min-w-0 break-words"><span class="block text-sm font-bold text-ink">{{ item.name }}</span><span class="block text-sm text-muted">{{ item.clients }} active {{ item.clients === 1 ? 'client' : 'clients' }}</span></span>
              <span class="text-xl font-extrabold text-gold tabular-nums">{{ item.score ?? '–' }}</span>
              <span class="col-start-2 col-end-4"><span aria-hidden="true" class="block h-1.5 overflow-hidden rounded-full bg-[#3a3831]"><span class="block h-full rounded-full bg-gold" :style="{ width: `${item.score ?? 0}%` }" /></span></span>
            </button>
          </li></ol>
        </section>
        <section v-if="trainer" class="min-w-0 rounded-2xl border border-edge bg-[#19191b] shadow-business-card" aria-labelledby="trainer-scorecard">
          <header class="flex flex-wrap items-center justify-between gap-4 rounded-t-2xl border-b border-edge bg-[#202022] p-4 sm:p-5">
            <div class="flex min-w-0 items-center gap-3">
              <span aria-hidden="true" class="grid size-11 shrink-0 place-items-center rounded-xl border border-[#534522] bg-[#302819] text-sm font-bold text-gold">{{ avatar(trainer.name) }}</span>
              <div class="min-w-0 break-words"><p class="text-sm font-semibold text-gold">Trainer scorecard</p><h2 id="trainer-scorecard" class="text-xl font-bold tracking-tight">{{ trainer.name }}</h2><p class="mt-0.5 text-sm text-muted">{{ planned(trainer.plannedThrough) }}</p></div>
            </div>
            <button v-if="can.seeAllTrainers()" type="button" :class="button" @click="seeClients(trainer.id)">See their clients<Icon name="right" :size="16" /></button>
          </header>
          <p v-if="trainer.score === null" class="p-5 text-sm text-muted">No clients yet, so there is nothing to score.</p>
          <div v-else class="grid gap-4 p-4 sm:grid-cols-2 sm:p-5">
            <div v-for="group in groups" :key="group.title" class="min-w-0 rounded-xl border border-edge bg-canvas px-3">
              <h3 class="border-b border-edge py-2.5 text-sm font-bold text-ink">{{ group.title }}</h3>
              <dl class="divide-y divide-edge"><div v-for="item in group.items" :key="item.label" class="flex min-h-11 items-center justify-between gap-2 py-2 text-sm"><dt class="text-muted">{{ item.label }}</dt><dd class="shrink-0 font-bold text-ink tabular-nums">{{ item.value }}</dd></div></dl>
            </div>
          </div>
          <footer class="flex flex-wrap items-center gap-2 border-t border-edge px-4 py-3 sm:px-5">
            <span class="mr-1 text-sm font-semibold text-muted">Client status</span>
            <span class="inline-flex items-center gap-1.5 rounded-md border border-edge bg-panel px-2 py-1 text-xs font-semibold"><Icon name="check" :size="14" />{{ trainer.onTrack }} on track</span>
            <span :class="`inline-flex items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${coachingSelected}`"><Icon name="alert" :size="14" />{{ trainer.atRisk }} at risk</span>
          </footer>
        </section>
      </div>
      <section v-if="data.unassignedMembers > 0" class="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-[#534522] bg-[#242016] p-4">
        <div class="flex items-start gap-3"><span class="mt-0.5 text-gold"><Icon name="users" /></span><div><h2 class="text-sm font-bold">{{ data.unassignedMembers }} {{ data.unassignedMembers === 1 ? 'member has' : 'members have' }} no trainer</h2><p class="mt-0.5 text-sm text-muted">Review members who aren’t assigned to a trainer.</p></div></div>
        <RouterLink to="/members" :class="`${button} text-gold`">View unassigned<Icon name="right" :size="16" /></RouterLink>
      </section>
      <section class="rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5">
        <h2 class="text-base font-bold tracking-tight">How the follow-up score is calculated</h2>
        <ul class="mt-3 grid gap-2.5 min-[480px]:grid-cols-2 @4xl:grid-cols-4"><li v-for="weight in scoreWeights" :key="weight.label" class="flex min-w-0 items-start gap-2.5 rounded-lg border border-edge bg-canvas px-3 py-2.5 text-sm"><span class="shrink-0 font-bold text-gold tabular-nums">{{ weight.value }}%</span><span class="text-muted">{{ weight.label }}</span></li></ul>
        <p class="mt-3 text-sm text-muted">Progress to target is how far each client has moved from their first weight to their target weight.</p>
      </section>
    </template>
  </div>
</template>
