<script setup lang="ts">
import { computed } from 'vue'
import ClientTable from '../components/ClientTable.vue'
import { api } from '../lib/api'
import { money, statusText } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data, loading, error } = useLoad(() => api('/reports/overview'))
const STATUSES = ['on_track', 'needs_attention', 'at_risk', 'away', 'getting_started']
const maxMonth = computed(() => Math.max(1, ...(data.value?.collectedByMonth.map((m: any) => m.totalPaise) ?? [1])))
const monthLabel = (m: string) => new Date(`${m}-01T00:00:00`).toLocaleDateString('en-IN', { month: 'short', year: '2-digit' })
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Overview</h1>
      <p class="muted">Your gym at a glance.</p>
    </div>
    <RouterLink class="btn primary" to="/members?add=1">Add a member</RouterLink>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <div class="card stat"><div class="label">Active members</div><div class="value">{{ data.activeMembers }}</div></div>
      <RouterLink class="card stat" to="/members?fee=overdue" style="color: inherit; text-decoration: none">
        <div class="label">Fees overdue</div><div class="value">{{ data.fees.overdue }}</div><div class="hint">No payment date, or it has passed</div>
      </RouterLink>
      <RouterLink class="card stat" to="/members?fee=due_soon" style="color: inherit; text-decoration: none">
        <div class="label">Renewals in 7 days</div><div class="value">{{ data.fees.due_soon }}</div>
      </RouterLink>
      <RouterLink class="card stat" to="/clients" style="color: inherit; text-decoration: none">
        <div class="label">At risk</div><div class="value">{{ data.statusCounts.at_risk }}</div><div class="hint">Last 7 days</div>
      </RouterLink>
    </div>

    <div class="grid c2">
      <div class="card stack">
        <h2>Fees collected by month</h2>
        <p v-if="!data.collectedByMonth.length" class="muted">No payments recorded yet.</p>
        <div v-for="m in data.collectedByMonth" :key="m.month" class="row" style="flex-wrap: nowrap">
          <span style="width: 56px" class="muted small">{{ monthLabel(m.month) }}</span>
          <div class="bar grow" style="height: 10px"><i style="background: var(--primary)" :style="{ width: (m.totalPaise / maxMonth) * 100 + '%' }"></i></div>
          <b class="num" style="min-width: 90px; text-align: right">{{ money(m.totalPaise) }}</b>
        </div>
      </div>
      <div class="card stack">
        <h2>Member status, last 7 days</h2>
        <div v-for="s in STATUSES" :key="s" class="row between">
          <RouterLink to="/clients" style="color: inherit">{{ statusText(s) }}</RouterLink><b class="num">{{ data.statusCounts[s] }}</b>
        </div>
      </div>
    </div>

    <div class="card flush">
      <div class="card-head"><h2>Members at risk</h2><RouterLink to="/clients" class="small">All clients</RouterLink></div>
      <p v-if="!data.atRisk.length" class="empty">Nobody is at risk right now.</p>
      <ClientTable v-else :clients="data.atRisk" show-trainer />
    </div>
  </div>
</template>
