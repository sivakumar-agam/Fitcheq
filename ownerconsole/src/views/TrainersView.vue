<script setup lang="ts">
import { ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const router = useRouter()
const days = ref(14)
const { data, loading, error, reload } = useLoad(() => api('/coaching/trainers', { query: { days: days.value } }))
watch(days, reload)
const tone = (n: number | null) => (n === null ? 'none' : n < 40 ? 'bad' : n < 70 ? 'warn' : 'good')
const pct = (n: number | null) => (n === null ? '–' : `${n}%`)
const planned = (d: string | null) => {
  if (!d) return 'No plans yet'
  const diff = Math.round((new Date(d + 'T00:00:00').getTime() - new Date(new Date().toDateString()).getTime()) / 86_400_000)
  return diff < 0 ? `Plans ended ${-diff} day${diff === -1 ? '' : 's'} ago` : diff === 0 ? 'Plans run to today' : `Plans run ${diff} day${diff === 1 ? '' : 's'} ahead`
}
const seeClients = (id: string) => router.push({ path: '/clients', query: { trainer: id, days: String(days.value) } })
</script>

<template>
  <PageHeader :title="can.seeAllTrainers() ? 'Trainer performance' : 'My score'" eyebrow="Performance" icon="star" :description="`Who is doing well and who follows up with their clients. Last ${days} days.`">
    <template #actions>
      <div class="seg" role="group" aria-label="Period"><button v-for="d in [7, 14, 30]" :key="d" type="button" :aria-pressed="days === d" @click="days = d">{{ d }} days</button></div>
    </template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading && !data" kind="cards" :rows="2" />
  <div v-else-if="data" class="stack">
    <div v-if="data.unassignedMembers" class="notice warning with-icon">
      <Icon name="users" :size="16" />
      <span><b>{{ data.unassignedMembers }} member{{ data.unassignedMembers === 1 ? ' has' : 's have' }} no trainer.</b> Assign {{ data.unassignedMembers === 1 ? 'them' : 'them' }} from <RouterLink to="/members">Members</RouterLink> → Edit.</span>
    </div>
    <div v-if="!data.trainers.length" class="card flush"><EmptyState icon="star" title="There are no active trainers yet" text="Scores appear here once a trainer has clients to follow up with." /></div>
    <div v-else class="tgrid">
      <article v-for="(t, i) in data.trainers" :key="t.id" class="card tcard">
        <header class="tcard-head">
          <span class="rank" :class="{ top: Number(i) === 0 && t.score !== null }"><Icon v-if="Number(i) === 0 && t.score !== null" name="medal" :size="16" /><b v-else class="num">{{ Number(i) + 1 }}</b></span>
          <div class="tcard-name">
            <h2>{{ t.name }}</h2>
            <p class="muted small">{{ t.clients }} active client{{ t.clients === 1 ? '' : 's' }} · {{ planned(t.plannedThrough) }}</p>
          </div>
        </header>
        <div class="tscore">
          <b class="num" :class="tone(t.score)">{{ t.score ?? '–' }}</b>
          <div class="bar" :class="tone(t.score)" role="progressbar" aria-label="Follow-up score" :aria-valuenow="t.score ?? 0" aria-valuemin="0" aria-valuemax="100"><i :style="{ width: (t.score ?? 0) + '%' }"></i></div>
        </div>
        <p v-if="t.score === null" class="muted small">No clients yet, so there is nothing to score.</p>
        <dl v-else class="tmetrics">
          <div><dt>Plans ready, next 3 days</dt><dd>{{ pct(t.components.plansReady) }}</dd></div>
          <div><dt>Away clients reminded</dt><dd>{{ t.awayClientsReminded }} of {{ t.awayClients }}</dd></div>
          <div><dt>Reminders sent</dt><dd>{{ t.remindersSent }}</dd></div>
          <div><dt>Client workouts done</dt><dd>{{ pct(t.components.workoutsDone) }}</dd></div>
          <div><dt>Client meals had</dt><dd>{{ pct(t.components.mealsHad) }}</dd></div>
          <div><dt>Average progress to target</dt><dd>{{ pct(t.avgProgressPercent) }}</dd></div>
          <div><dt>On track · at risk</dt><dd class="row" style="gap: 6px"><span class="badge success plain">{{ t.onTrack }}</span><span class="badge danger plain">{{ t.atRisk }}</span></dd></div>
        </dl>
        <button v-if="can.seeAllTrainers()" type="button" class="btn" @click="seeClients(t.id)"><Icon name="users" :size="16" />See their clients</button>
      </article>
    </div>
    <p class="muted small">Follow-up score: plans set for the next 3 days (35%), away clients reminded by their trainer within 3 days (25%), client workouts done (25%), client meals had (15%). Progress to target is how far each client has moved from their first weight to their target weight.</p>
  </div>
</template>
