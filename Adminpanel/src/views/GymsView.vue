<script setup lang="ts">
import { ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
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

const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()
function clearFilters() {
  status.value = ''
  q.value = ''
}
function billingNote(sub: any) {
  if (!sub) return ''
  if (sub.state === 'trialing') return sub.trialEndsOn ? `Trial ends ${date(sub.trialEndsOn)}` : 'Trial starts on approval'
  if (sub.currentPeriodEnd) return `Paid to ${date(sub.currentPeriodEnd)}`
  return ''
}
</script>

<template>
  <PageHeader title="Gyms" eyebrow="Overview" icon="building" description="Every gym on the platform, and those asking to join.">
    <template v-if="data && !loading" #badges><span class="chip num">{{ data.length }}</span></template>
    <template v-if="can.manageGyms()" #actions><RouterLink class="btn primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard a gym</RouterLink></template>
  </PageHeader>
  <div class="stack">
    <div class="toolbar">
      <div class="tabs" role="group" aria-label="Status">
        <button v-for="f in FILTERS" :key="f.value" class="tab" type="button" :aria-pressed="status === f.value" @click="status = f.value">{{ f.label }}</button>
      </div>
      <span class="spacer"></span>
      <div class="search"><Icon name="search" :size="16" /><input v-model="q" class="input" type="search" placeholder="Search name, city or phone" aria-label="Search gyms" /></div>
    </div>
    <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
    <Skeleton v-if="loading" kind="table" />
    <div v-else class="card flush">
      <EmptyState v-if="data && !data.length" :icon="status || q ? 'search' : 'building'" :title="status || q ? 'No gyms match these filters' : 'No gyms yet'" :text="status || q ? 'Try another status or search.' : 'Onboard a gym to create its owner account and start its trial.'">
        <button v-if="status || q" class="btn" type="button" @click="clearFilters">Clear filters</button>
        <RouterLink v-else-if="can.manageGyms()" class="btn primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard the first gym</RouterLink>
      </EmptyState>
      <div v-else class="table-wrap">
        <table>
          <thead>
            <tr><th>Gym</th><th>Owner</th><th>Status</th><th>Plan</th><th>Subscription</th><th>Joined</th></tr>
          </thead>
          <tbody>
            <tr v-for="gym in data" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td>
                <div class="cell-main"><span class="ini">{{ initials(gym.name) }}</span><div>
                  <RouterLink :to="`/gyms/${gym.id}`" style="color: inherit; font-weight: 650" @click.stop>{{ gym.name }}</RouterLink>
                  <div class="muted small">{{ gym.city || '–' }}</div>
                </div></div>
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
