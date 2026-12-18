<script setup lang="ts">
import { ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const route = useRoute()
const status = ref(typeof route.query.status === 'string' ? route.query.status : '')
const q = ref('')
const { data, loading, error, reload } = useLoad(() => api<any[]>('/platform/gyms', { query: { status: status.value, q: q.value.trim() } }))

let timer: ReturnType<typeof setTimeout>
watch(status, reload)
watch(q, () => {
  clearTimeout(timer)
  timer = setTimeout(reload, 250)
})

const FILTERS = [
  { value: '', label: 'All' },
  { value: 'pending_approval', label: 'Waiting for approval' },
  { value: 'active', label: 'Active' },
  { value: 'suspended', label: 'Suspended' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'closed', label: 'Closed' },
]

function billingNote(sub: any) {
  if (!sub) return ''
  if (sub.state === 'trialing') return sub.trialEndsOn ? `Trial ends ${date(sub.trialEndsOn)}` : 'Trial starts on approval'
  if (sub.currentPeriodEnd) return `Paid to ${date(sub.currentPeriodEnd)}`
  return ''
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Gyms</h1>
      <p class="muted">Every gym on the platform, and those asking to join.</p>
    </div>
    <RouterLink v-if="can.manageGyms()" class="btn primary" to="/gyms/new">Onboard a gym</RouterLink>
  </div>
  <div class="stack">
    <div class="row between">
      <div class="tabs">
        <button v-for="f in FILTERS" :key="f.value" class="tab" :aria-pressed="status === f.value" @click="status = f.value">{{ f.label }}</button>
      </div>
      <input v-model="q" class="input" style="max-width: 260px" type="search" placeholder="Search name, city or phone" aria-label="Search gyms" />
    </div>
    <p v-if="error" class="notice danger">{{ error }}</p>
    <div class="card flush">
      <p v-if="loading" class="empty">Loading…</p>
      <div v-else-if="data && !data.length" class="empty">
        <p>{{ status || q ? 'No gyms match these filters.' : 'No gyms yet.' }}</p>
        <RouterLink v-if="!status && !q && can.manageGyms()" class="btn primary" style="margin-top: 12px" to="/gyms/new">Onboard the first gym</RouterLink>
      </div>
      <div v-else class="table-wrap">
        <table>
          <thead>
            <tr><th>Gym</th><th>Owner</th><th>Status</th><th>Plan</th><th>Subscription</th><th>Joined</th></tr>
          </thead>
          <tbody>
            <tr v-for="gym in data" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td>
                <RouterLink :to="`/gyms/${gym.id}`" style="color: inherit; font-weight: 650" @click.stop>{{ gym.name }}</RouterLink>
                <div class="muted small">{{ gym.city || '–' }}</div>
              </td>
              <td>{{ gym.owner?.name ?? '–' }}<div class="muted small num">{{ gym.owner?.phone }}</div></td>
              <td><StatusBadge :status="gym.status" /></td>
              <td>{{ gym.subscription?.planName ?? '–' }}</td>
              <td>
                <StatusBadge v-if="gym.subscription" :status="gym.subscription.state" />
                <div class="muted small">{{ billingNote(gym.subscription) }}</div>
              </td>
              <td class="muted nowrap">{{ date(gym.createdAt) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
