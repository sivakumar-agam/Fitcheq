<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import ClientTable from '../components/ClientTable.vue'
import EmptyState from '../components/EmptyState.vue'
import PageHeader from '../components/PageHeader.vue'
import RemindDialog from '../components/RemindDialog.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { statusText } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const route = useRoute()
const qDays = Number(route.query.days)
const days = ref([7, 14, 30].includes(qDays) ? qDays : 14)
const trainerId = ref(typeof route.query.trainer === 'string' ? route.query.trainer : '')
const status = ref('')
const remind = ref<any>(null)
const { data, loading, error, reload } = useLoad(() => api('/coaching/clients', { query: { days: days.value, trainerId: trainerId.value } }))
const { data: staff } = useLoad(async () => (can.seeAllTrainers() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
watch([days, trainerId], reload)
const STATUSES = ['at_risk', 'away', 'needs_attention', 'getting_started', 'on_track']
const trainerName = computed(() => staff.value?.find((t: any) => t.id === trainerId.value)?.name ?? null)
const blurb = computed(() => `${trainerName.value ? `${trainerName.value}'s clients` : 'Most urgent first. Active members only; frozen members are left out'} · last ${days.value} days`)
const CARDS: [string, string][] = [['on_track', 'good'], ['needs_attention', 'warn'], ['at_risk', 'bad'], ['away', 'bad'], ['getting_started', '']]
const shown = () => (data.value?.clients ?? []).filter((c: any) => !status.value || c.status === status.value)
</script>

<template>
  <PageHeader :title="can.seeAllTrainers() ? 'Client performance' : 'My clients'" eyebrow="Performance" icon="chart" :description="blurb">
    <template #actions>
      <div class="seg" role="group" aria-label="Period"><button v-for="d in [7, 14, 30]" :key="d" type="button" :aria-pressed="days === d" @click="days = d">{{ d }} days</button></div>
    </template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <div v-else class="stack">
    <div v-if="data" class="grid c4 stat-cards">
      <button v-for="[s, t] in CARDS" :key="s" type="button" class="card stat" :class="t" :aria-pressed="status === s" @click="status = status === s ? '' : s"><span class="muted small">{{ statusText(s) }}</span><b class="num">{{ data.counts[s] }}</b></button>
    </div>
    <div v-if="data" class="toolbar">
      <div class="tabs" role="group" aria-label="Status">
        <button class="tab" type="button" :aria-pressed="status === ''" @click="status = ''">All <span class="count">{{ data.total }}</span></button>
        <button v-for="s in STATUSES" :key="s" class="tab" type="button" :aria-pressed="status === s" @click="status = s">{{ statusText(s) }} <span class="count">{{ data.counts[s] }}</span></button>
      </div>
      <span class="spacer"></span>
      <select v-if="staff?.length" v-model="trainerId" class="input" aria-label="Trainer">
        <option value="">All trainers</option>
        <option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option>
      </select>
    </div>
    <Skeleton v-if="loading" kind="table" />
    <div v-else class="card flush">
      <EmptyState v-if="!shown().length" icon="users" :title="status ? 'No clients with this status' : 'No clients to show yet'" :text="status ? 'Pick another status, or a longer period.' : 'Clients appear here once members are assigned to a trainer.'" />
      <ClientTable v-else :clients="shown()" :show-trainer="can.seeAllTrainers()" @remind="remind = $event" />
    </div>
  </div>
  <p v-if="data" class="muted small">On track: {{ 70 }}%+ of workouts and meals done, and a workout in the last 2 days. At risk: no workout for 5+ days, or under 40% of workouts done. Away: no activity for 3+ days.</p>
  <RemindDialog :client="remind" @close="remind = null" @sent="reload" />
</template>
