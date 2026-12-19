<script setup lang="ts">
import { ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date } from '../lib/format'
import { avatar, avatarBox, button, chip, coachingControl, coachingIdle, coachingSelected, errorNotice, input, primary, table, tableWrap, td, th, trLink } from '../lib/ui'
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
    <template v-if="data && !loading" #badges><span :class="`${chip} tabular-nums`">{{ data.length }}</span></template>
    <template v-if="can.manageGyms()" #actions><RouterLink :class="primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard a gym</RouterLink></template>
  </PageHeader>
  <div class="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-edge bg-[#19191b] px-4 py-3 sm:px-5">
    <div class="flex flex-wrap gap-1" role="group" aria-label="Status">
      <button v-for="f in FILTERS" :key="f.value" type="button" :aria-pressed="status === f.value" :class="`${coachingControl} ${status === f.value ? coachingSelected : coachingIdle}`" @click="status = f.value">{{ f.label }}</button>
    </div>
    <div class="relative w-full sm:w-72"><span class="pointer-events-none absolute inset-y-0 left-3 grid place-items-center text-muted"><Icon name="search" :size="16" /></span><input v-model="q" :class="`${input} pl-9`" type="search" placeholder="Search name, city or phone" aria-label="Search gyms" /></div>
  </div>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-if="loading" kind="table" />
  <Panel v-else title="All gyms">
    <EmptyState v-if="data && !data.length" :icon="status || q ? 'search' : 'building'" :title="status || q ? 'No gyms match these filters' : 'No gyms yet'" :text="status || q ? 'Try another status or search.' : 'Onboard a gym to create its owner account and start its trial.'">
      <button v-if="status || q" :class="button" type="button" @click="clearFilters">Clear filters</button>
      <RouterLink v-else-if="can.manageGyms()" :class="primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard the first gym</RouterLink>
    </EmptyState>
    <div v-else :class="tableWrap">
      <table :class="table">
        <thead>
          <tr><th :class="th">Gym</th><th :class="th">Owner</th><th :class="th">Status</th><th :class="th">Plan</th><th :class="th">Subscription</th><th :class="th">Joined</th></tr>
        </thead>
        <tbody>
          <tr v-for="gym in data" :key="gym.id" :class="trLink" @click="$router.push(`/gyms/${gym.id}`)">
            <td :class="td">
              <div class="flex items-center gap-3"><span :class="avatarBox">{{ avatar(gym.name) }}</span><div>
                <RouterLink :to="`/gyms/${gym.id}`" class="font-bold hover:text-gold" @click.stop>{{ gym.name }}</RouterLink>
                <div class="text-xs text-muted">{{ gym.city || '–' }}</div>
              </div></div>
            </td>
            <td :class="td">{{ gym.owner?.name ?? '–' }}<div class="text-xs text-muted tabular-nums">{{ gym.owner?.phone }}</div></td>
            <td :class="td"><StatusBadge :status="gym.status" /></td>
            <td :class="td">{{ gym.subscription?.planName ?? '–' }}</td>
            <td :class="td">
              <StatusBadge v-if="gym.subscription" :status="gym.subscription.state" />
              <div class="mt-1 text-xs text-muted">{{ billingNote(gym.subscription) }}</div>
            </td>
            <td :class="`${td} whitespace-nowrap text-muted`">{{ date(gym.createdAt) }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </Panel>
</template>
