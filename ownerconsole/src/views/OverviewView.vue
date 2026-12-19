<script setup lang="ts">
import { computed } from 'vue'
import ClientTable from '../components/ClientTable.vue'
import CountUp from '../components/CountUp.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can, session } from '../lib/api'
import { money, statusText, tone } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data, loading, error } = useLoad(() => api('/reports/overview'))
const STATUSES = ['on_track', 'needs_attention', 'at_risk', 'away', 'getting_started']
const maxMonth = computed(() => Math.max(1, ...(data.value?.collectedByMonth.map((m: any) => m.totalPaise) ?? [1])))
const today = new Date().toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
const months = computed<any[]>(() => data.value?.collectedByMonth ?? [])
const thisTotal = computed(() => months.value.at(-1)?.totalPaise ?? 0)
const thisMonth = computed(() => (months.value.at(-1) ? monthLabel(months.value.at(-1).month).split(' ')[0] : 'this month'))
const delta = computed(() => (months.value.length > 1 ? thisTotal.value - months.value.at(-2).totalPaise : 0))
const deltaText = computed(() => (months.value.length > 1 ? `${delta.value >= 0 ? '+' : '−'}${money(Math.abs(delta.value))} vs last month` : 'First month of payments'))
const share = (n: number) => Math.round((n / Math.max(1, data.value?.activeMembers ?? 1)) * 100)
const monthLabel = (m: string) => new Date(`${m}-01T00:00:00`).toLocaleDateString('en-IN', { month: 'short', year: '2-digit' })
</script>

<template>
  <PageHeader hero title="Business" icon="home" :description="`${today} · ${session.gymName}`">
    <template v-if="can.manageMembers()" #actions><RouterLink class="btn primary" to="/members?add=1"><Icon name="user-plus" :size="16" />Add member</RouterLink></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="stack"><Skeleton kind="kpi" /><Skeleton kind="cards" :rows="2" /></div>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <div class="kpi gold"><span class="tile"><Icon name="rupee" /></span><div class="label">Fees collected, {{ thisMonth }}</div><div class="value"><CountUp :value="thisTotal" :format="money" /></div><div class="hint" :class="delta >= 0 ? 'good-text' : ''">{{ deltaText }}</div></div>
      <RouterLink class="kpi bad" to="/members?fee=overdue"><span class="tile"><Icon name="alert" /></span><div class="label">Fees overdue</div><div class="value"><CountUp :value="data.fees.overdue" /></div><div class="hint">members, no payment date or it has passed</div></RouterLink>
      <RouterLink class="kpi" to="/members?fee=due_soon"><span class="tile"><Icon name="refresh" /></span><div class="label">Renewals, next 7 days</div><div class="value"><CountUp :value="data.fees.due_soon" /></div><div class="hint">members</div></RouterLink>
      <RouterLink class="kpi good" to="/members"><span class="tile"><Icon name="users" /></span><div class="label">Active members</div><div class="value"><CountUp :value="data.activeMembers" /></div><div class="hint">{{ data.statusCounts.at_risk }} at risk this week</div></RouterLink>
    </div>

    <div class="section-title">Analytics and insights</div>
    <div class="grid c2">
      <div class="card flush">
        <div class="card-head"><h2><Icon name="chart" />Fees collected</h2><span v-if="data.collectedByMonth.length" class="muted small">Last {{ data.collectedByMonth.length }} month{{ data.collectedByMonth.length === 1 ? "" : "s" }}</span></div>
        <EmptyState v-if="!data.collectedByMonth.length" icon="rupee" title="No payments recorded yet" text="Record a member's payment and your monthly collections start to chart here." />
        <div v-else class="stack" style="padding: 18px">
          <div class="chart" role="img" :aria-label="'Monthly collections, ' + data.collectedByMonth.length + ' months'">
            <div v-for="m in data.collectedByMonth" :key="m.month" class="col">
              <span class="amt num">{{ money(m.totalPaise) }}</span>
              <div class="colbar"><i :class="{ cur: m.month === data.collectedByMonth[data.collectedByMonth.length - 1].month }" :style="{ height: Math.max(3, (m.totalPaise / maxMonth) * 100) + '%' }"></i></div>
              <span class="mon small">{{ monthLabel(m.month) }}</span>
            </div>
          </div>
        </div>
      </div>
      <div class="card flush">
        <div class="card-head"><h2><Icon name="activity" />Member status, last 7 days</h2><RouterLink to="/clients" class="small">Details ›</RouterLink></div>
        <RouterLink v-for="s in STATUSES" :key="s" to="/clients" class="share">
          <span class="who-row"><span class="dot" :class="tone(s)"></span>{{ statusText(s) }}</span>
          <span class="bar" :class="tone(s) || 'neutral'" aria-hidden="true"><i :style="{ width: share(data.statusCounts[s]) + '%' }"></i></span>
          <b class="num">{{ data.statusCounts[s] }}</b>
        </RouterLink>
      </div>
    </div>

    <div class="section-title">Member follow-up</div>
    <div class="card flush">
      <div class="card-head"><h2><Icon name="alert" />Members at risk</h2><RouterLink to="/clients" class="small">All clients ›</RouterLink></div>
      <EmptyState v-if="!data.atRisk.length" compact icon="check" title="Nobody is at risk right now" text="Members who miss most of their week show up here, so you can call them first." />
      <ClientTable v-else :clients="data.atRisk" show-trainer />
    </div>
  </div>
</template>

<style scoped>
.chart { display: flex; align-items: flex-end; gap: 10px; height: 220px; overflow-x: auto; }
.col { flex: 1; min-width: 44px; display: flex; flex-direction: column; align-items: center; gap: 6px; height: 100%; }
.amt { font-size: 11.5px; color: var(--text-2); white-space: nowrap; }
.colbar { flex: 1; width: 100%; display: flex; align-items: flex-end; border-bottom: 1px solid var(--divider); }
.colbar i { display: block; width: 100%; border-radius: 6px 6px 0 0; background: color-mix(in srgb, var(--primary) 35%, var(--sunken)); }
.colbar i.cur { background: linear-gradient(180deg, #efc454, #c8962c); }
.good-text { color: var(--success); font-weight: 600; }
</style>
