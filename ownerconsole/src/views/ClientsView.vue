<script setup lang="ts">
import { ref, watch } from 'vue'
import ClientTable from '../components/ClientTable.vue'
import RemindDialog from '../components/RemindDialog.vue'
import { api, can } from '../lib/api'
import { statusText } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const days = ref(7)
const trainerId = ref('')
const status = ref('')
const remind = ref<any>(null)
const { data, loading, error, reload } = useLoad(() => api('/coaching/clients', { query: { days: days.value, trainerId: trainerId.value } }))
const { data: staff } = useLoad(async () => (can.seeAllTrainers() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
watch([days, trainerId], reload)
const STATUSES = ['at_risk', 'away', 'needs_attention', 'getting_started', 'on_track']
const shown = () => (data.value?.clients ?? []).filter((c: any) => !status.value || c.status === status.value)
</script>

<template>
  <div class="page-head">
    <div>
      <h1>{{ can.seeAllTrainers() ? 'Client performance' : 'My clients' }}</h1>
      <p class="muted">Most urgent first. Active members only; frozen members are left out.</p>
    </div>
    <div class="row">
      <select v-if="staff?.length" v-model="trainerId" class="input" style="width: 180px" aria-label="Trainer">
        <option value="">All trainers</option>
        <option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option>
      </select>
      <div class="tabs"><button v-for="d in [7, 14, 30]" :key="d" class="tab" :aria-pressed="days === d" @click="days = d">{{ d }} days</button></div>
    </div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <div v-else class="stack">
    <div v-if="data" class="tabs">
      <button class="tab" :aria-pressed="status === ''" @click="status = ''">All {{ data.total }}</button>
      <button v-for="s in STATUSES" :key="s" class="tab" :aria-pressed="status === s" @click="status = s">{{ statusText(s) }} {{ data.counts[s] }}</button>
    </div>
    <div class="card flush">
      <p v-if="loading" class="empty">Loading…</p>
      <p v-else-if="!shown().length" class="empty">No clients to show.</p>
      <ClientTable v-else :clients="shown()" :show-trainer="can.seeAllTrainers()" @remind="remind = $event" />
    </div>
  </div>
  <RemindDialog :client="remind" @close="remind = null" @sent="reload" />
</template>
