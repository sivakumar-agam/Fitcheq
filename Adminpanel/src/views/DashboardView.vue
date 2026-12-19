<script setup lang="ts">
import { computed } from 'vue'
import CountUp from '../components/CountUp.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Section from '../components/Section.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, dateTime, money, tone } from '../lib/format'
import { errorNotice, primary } from '../lib/ui'
import { useLoad } from '../lib/useLoad'

const { data, loading, error } = useLoad(() => api('/platform/dashboard'))
const STATES = ['trialing', 'active', 'past_due', 'grace', 'trial_expired', 'suspended', 'cancel_scheduled']
const stateTotal = computed(() => Math.max(1, STATES.reduce((sum, s) => sum + (data.value?.subscriptionStates[s] ?? 0), 0)))
const today = new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'short', year: 'numeric' })

const kpi = 'group block min-w-0 rounded-2xl border border-edge bg-linear-to-b from-[#222225] to-[#1c1c1f] p-5 shadow-business-card'
const kpiLink = `${kpi} transition-colors hover:border-[#6c5a2c]`
const tile = 'mb-3 grid size-10 place-items-center rounded-lg border border-[#534522] bg-[#302819] text-gold'
const BAR: Record<string, string> = { success: 'bg-[#4ade80]', danger: 'bg-[#f87171]', warning: 'bg-gold', info: 'bg-[#6aa8ff]', '': 'bg-muted' }
</script>

<template>
  <PageHeader hero title="Dashboard" icon="chart" eyebrow="Platform overview" :description="`${today} · How the platform is doing today.`">
    <template v-if="can.manageGyms()" #actions><RouterLink :class="primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard a gym</RouterLink></template>
  </PageHeader>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="space-y-5"><Skeleton kind="kpi" /><Skeleton kind="cards" :rows="2" /></div>
  <div v-else-if="data" class="space-y-5">
    <div class="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
      <RouterLink :class="kpiLink" to="/gyms?status=active">
        <span :class="tile"><Icon name="building" /></span>
        <div class="text-sm text-muted">Active gyms</div>
        <div class="mt-1 text-3xl font-extrabold tracking-tight"><CountUp :value="data.gyms.byStatus.active ?? 0" /></div>
        <div class="mt-1 text-xs text-muted">{{ data.gyms.total }} in total</div>
      </RouterLink>
      <div :class="kpi">
        <span :class="tile"><Icon name="rupee" /></span>
        <div class="text-sm text-muted">Monthly recurring revenue</div>
        <div class="mt-1 text-3xl font-extrabold tracking-tight text-gold"><CountUp :value="data.mrrPaise" :format="money" /></div>
        <div class="mt-1 text-xs text-muted">Before tax, paying gyms only</div>
      </div>
      <div :class="kpi">
        <span :class="tile"><Icon name="wallet" /></span>
        <div class="text-sm text-muted">Collected, last 30 days</div>
        <div class="mt-1 text-3xl font-extrabold tracking-tight"><CountUp :value="data.collected30Paise" :format="money" /></div>
        <div class="mt-1 text-xs text-muted">Including tax</div>
      </div>
      <RouterLink :class="kpiLink" to="/invoices">
        <span :class="tile"><Icon name="alert" /></span>
        <div class="text-sm text-muted">Overdue</div>
        <div :class="`mt-1 text-3xl font-extrabold tracking-tight ${data.overdueCount ? 'text-[#ff9b9b]' : ''}`"><CountUp :value="data.overduePaise" :format="money" /></div>
        <div class="mt-1 text-xs text-muted">{{ data.overdueCount }} invoice{{ data.overdueCount === 1 ? '' : 's' }} · {{ money(data.openPaise) }} open in all</div>
      </RouterLink>
    </div>

    <Section>Needs attention</Section>
    <div class="grid items-start gap-4 lg:grid-cols-2">
      <Panel title="Waiting for approval">
        <template #action><RouterLink to="/gyms?status=pending_approval" class="text-sm font-semibold text-gold hover:underline">View all ›</RouterLink></template>
        <EmptyState v-if="!data.pendingApprovals.length" compact icon="check" title="No sign-ups are waiting" text="New website sign-ups appear here for review." />
        <ul v-else class="divide-y divide-edge">
          <li v-for="gym in data.pendingApprovals" :key="gym.id" class="flex cursor-pointer items-center justify-between gap-3 px-4 py-3 hover:bg-white/3 sm:px-5" @click="$router.push(`/gyms/${gym.id}`)">
            <div class="min-w-0"><b class="block truncate">{{ gym.name }}</b><div class="text-xs text-muted">{{ gym.city || 'No city given' }}</div></div>
            <span class="shrink-0 text-xs text-muted">Signed up {{ date(gym.createdAt) }}</span>
          </li>
        </ul>
      </Panel>
      <Panel title="Trials ending in 7 days">
        <EmptyState v-if="!data.trialsEnding.length" compact icon="clock" title="No trials end this week" text="Gyms close to the end of their trial are listed here so you can follow up." />
        <ul v-else class="divide-y divide-edge">
          <li v-for="gym in data.trialsEnding" :key="gym.id" class="flex cursor-pointer items-center justify-between gap-3 px-4 py-3 hover:bg-white/3 sm:px-5" @click="$router.push(`/gyms/${gym.id}`)">
            <b class="min-w-0 truncate">{{ gym.name }}</b>
            <span class="shrink-0 text-xs text-muted">Ends {{ date(gym.trialEndsOn) }}</span>
          </li>
        </ul>
      </Panel>
    </div>

    <Section>Platform health</Section>
    <div class="grid items-start gap-4 lg:grid-cols-2">
      <Panel title="Subscriptions by state">
        <div v-for="state in STATES" :key="state" class="grid grid-cols-[minmax(110px,150px)_1fr_auto] items-center gap-3 border-b border-edge px-4 py-2.5 sm:px-5">
          <span><StatusBadge :status="state" /></span>
          <span class="h-1.5 overflow-hidden rounded-full bg-edge" aria-hidden="true"><i :class="`block h-full rounded-full ${BAR[tone(state)]}`" :style="{ width: ((data.subscriptionStates[state] ?? 0) / stateTotal) * 100 + '%' }" /></span>
          <b class="w-6 text-right tabular-nums">{{ data.subscriptionStates[state] ?? 0 }}</b>
        </div>
        <p class="px-4 py-3 text-xs text-muted sm:px-5">Counts gyms that are active on the platform.</p>
      </Panel>
      <Panel title="Recent activity">
        <template #action><RouterLink to="/audit" class="text-sm font-semibold text-gold hover:underline">View all ›</RouterLink></template>
        <EmptyState v-if="!data.recentActivity.length" compact icon="activity" title="Nothing has happened yet" />
        <ul v-else class="divide-y divide-edge">
          <li v-for="entry in data.recentActivity" :key="entry.id" class="flex items-start justify-between gap-3 px-4 py-3 sm:px-5">
            <div class="min-w-0 text-sm">{{ entry.summary }}<div class="text-xs text-muted">{{ entry.actorName }}</div></div>
            <span class="shrink-0 text-xs text-muted">{{ dateTime(entry.createdAt) }}</span>
          </li>
        </ul>
      </Panel>
    </div>
  </div>
</template>
