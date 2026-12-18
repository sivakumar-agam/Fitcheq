<script setup lang="ts">
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, dateTime, money } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data, loading, error } = useLoad(() => api('/platform/dashboard'))
const STATES = ['trialing', 'active', 'past_due', 'grace', 'trial_expired', 'suspended', 'cancel_scheduled']
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Dashboard</h1>
      <p class="muted">How the platform is doing today.</p>
    </div>
    <RouterLink v-if="can.manageGyms()" class="btn primary" to="/gyms/new">Onboard a gym</RouterLink>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <div class="card stat">
        <div class="label">Active gyms</div>
        <div class="value">{{ data.gyms.byStatus.active ?? 0 }}</div>
        <div class="hint">{{ data.gyms.total }} in total</div>
      </div>
      <div class="card stat">
        <div class="label">Monthly recurring revenue</div>
        <div class="value">{{ money(data.mrrPaise) }}</div>
        <div class="hint">Before tax, paying gyms only</div>
      </div>
      <div class="card stat">
        <div class="label">Collected, last 30 days</div>
        <div class="value">{{ money(data.collected30Paise) }}</div>
        <div class="hint">Including tax</div>
      </div>
      <div class="card stat">
        <div class="label">Overdue</div>
        <div class="value">{{ money(data.overduePaise) }}</div>
        <div class="hint">{{ data.overdueCount }} invoice{{ data.overdueCount === 1 ? '' : 's' }} · {{ money(data.openPaise) }} open in all</div>
      </div>
    </div>

    <div class="grid c2">
      <div class="card flush">
        <div class="card-head"><h2>Waiting for approval</h2><RouterLink to="/gyms?status=pending_approval" class="small">View all</RouterLink></div>
        <p v-if="!data.pendingApprovals.length" class="empty">No sign-ups are waiting.</p>
        <table v-else>
          <tbody>
            <tr v-for="gym in data.pendingApprovals" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td><b>{{ gym.name }}</b><div class="muted small">{{ gym.city || 'No city given' }}</div></td>
              <td class="right muted small nowrap">Signed up {{ date(gym.createdAt) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="card flush">
        <div class="card-head"><h2>Trials ending in 7 days</h2></div>
        <p v-if="!data.trialsEnding.length" class="empty">No trials end this week.</p>
        <table v-else>
          <tbody>
            <tr v-for="gym in data.trialsEnding" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td><b>{{ gym.name }}</b></td>
              <td class="right muted small nowrap">Ends {{ date(gym.trialEndsOn) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <div class="grid c2">
      <div class="card">
        <h2 style="margin-bottom: 12px">Subscriptions by state</h2>
        <div class="stack-sm">
          <div v-for="state in STATES" :key="state" class="row between">
            <StatusBadge :status="state" />
            <b class="num">{{ data.subscriptionStates[state] ?? 0 }}</b>
          </div>
        </div>
        <p class="muted small" style="margin-top: 12px">Counts gyms that are active on the platform.</p>
      </div>
      <div class="card flush">
        <div class="card-head"><h2>Recent activity</h2><RouterLink to="/audit" class="small">View all</RouterLink></div>
        <p v-if="!data.recentActivity.length" class="empty">Nothing has happened yet.</p>
        <table v-else>
          <tbody>
            <tr v-for="entry in data.recentActivity" :key="entry.id">
              <td>{{ entry.summary }}<div class="muted small">{{ entry.actorName }}</div></td>
              <td class="right muted small nowrap">{{ dateTime(entry.createdAt) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
