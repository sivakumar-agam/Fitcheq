<script setup lang="ts">
import { ref, watch } from 'vue'
import { api } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const days = ref(7)
const { data, loading, error, reload } = useLoad(() => api('/coaching/trainers', { query: { days: days.value } }))
watch(days, reload)
const PARTS = [
  ['plansReady', 'Plans ready for the next 3 days', '35%'],
  ['awayReminded', 'Away clients reminded', '25%'],
  ['workoutsDone', 'Client workouts done', '25%'],
  ['mealsHad', 'Client meals had', '15%'],
]
const tone = (n: number) => (n < 40 ? 'bad' : n < 70 ? 'warn' : '')
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Trainer performance</h1>
      <p class="muted">The follow-up score out of 100. It rewards planning ahead, chasing absent clients, and clients actually doing the work.</p>
    </div>
    <div class="tabs"><button v-for="d in [7, 14, 30]" :key="d" class="tab" :aria-pressed="days === d" @click="days = d">{{ d }} days</button></div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="data" class="stack">
    <p v-if="!data.trainers.length" class="notice">There are no active trainers yet.</p>
    <div v-for="(t, i) in data.trainers" :key="t.id" class="card stack">
      <div class="row between">
        <div>
          <h2 style="font-size: 16px"><span class="muted">#{{ Number(i) + 1 }}</span> {{ t.name }}</h2>
          <p class="muted small">{{ t.clients }} client{{ t.clients === 1 ? '' : 's' }}<span v-if="t.awayClients"> · {{ t.awayClients }} away</span></p>
        </div>
        <div style="text-align: right">
          <div style="font-size: 28px; font-weight: 700; line-height: 1" class="num">{{ t.score ?? '–' }}</div>
          <div class="muted small">{{ t.score === null ? 'No clients' : 'out of 100' }}</div>
        </div>
      </div>
      <div v-if="t.score !== null" class="grid c4">
        <div v-for="[key, name, weight] in PARTS" :key="key" class="stack-sm">
          <div class="row between"><span class="small">{{ name }}</span><b class="num small">{{ t.components[key] }}%</b></div>
          <div class="bar" :class="tone(t.components[key])"><i :style="{ width: t.components[key] + '%' }"></i></div>
          <span class="muted small">Counts for {{ weight }}</span>
        </div>
      </div>
    </div>
  </div>
</template>
