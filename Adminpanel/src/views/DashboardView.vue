<script setup lang="ts">
import { computed } from 'vue'
import CountUp from '../components/CountUp.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, dateTime, money, tone } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data, loading, error } = useLoad(() => api('/platform/dashboard'))
const STATES = ['trialing', 'active', 'past_due', 'grace', 'trial_expired', 'suspended', 'cancel_scheduled']
const stateTotal = computed(() => Math.max(1, STATES.reduce((sum, s) => sum + (data.value?.subscriptionStates[s] ?? 0), 0)))
const today = new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'short', year: 'numeric' })
</script>

<template>
  <PageHeader hero title="Dashboard" icon="chart" :description="`${today} · How the platform is doing today.`">
    <template v-if="can.manageGyms()" #actions><RouterLink class="btn primary" to="/gyms/new"><Icon name="plus" :size="16" />Onboard a gym</RouterLink></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="stack"><Skeleton kind="kpi" /><Skeleton kind="cards" :rows="2" /></div>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <RouterLink class="kpi good" to="/gyms?status=active">
        <span class="tile"><Icon name="building" /></span>
        <div class="label">Active gyms</div>
        <div class="value"><CountUp :value="data.gyms.byStatus.active ?? 0" /></div>
        <div class="hint">{{ data.gyms.total }} in total</div>
      </RouterLink>
      <div class="kpi gold">
        <span class="tile"><Icon name="rupee" /></span>
        <div class="label">Monthly recurring revenue</div>
        <div class="value"><CountUp :value="data.mrrPaise" :format="money" /></div>
        <div class="hint">Before tax, paying gyms only</div>
      </div>
      <div class="kpi info">
        <span class="tile"><Icon name="wallet" /></span>
        <div class="label">Collected, last 30 days</div>
        <div class="value"><CountUp :value="data.collected30Paise" :format="money" /></div>
        <div class="hint">Including tax</div>
      </div>
      <RouterLink class="kpi" :class="data.overdueCount ? 'bad' : ''" to="/invoices">
        <span class="tile"><Icon name="alert" /></span>
        <div class="label">Overdue</div>
        <div class="value"><CountUp :value="data.overduePaise" :format="money" /></div>
        <div class="hint">{{ data.overdueCount }} invoice{{ data.overdueCount === 1 ? '' : 's' }} · {{ money(data.openPaise) }} open in all</div>
      </RouterLink>
    </div>

    <div class="section-title">Needs attention</div>
    <div class="grid c2" style="align-items: start">
      <div class="card flush">
        <div class="card-head"><h2><Icon name="inbox" />Waiting for approval</h2><RouterLink to="/gyms?status=pending_approval" class="small">View all ›</RouterLink></div>
        <EmptyState v-if="!data.pendingApprovals.length" compact icon="check" title="No sign-ups are waiting" text="New website sign-ups appear here for review." />
        <div v-else class="table-wrap narrow"><table>
          <tbody>
            <tr v-for="gym in data.pendingApprovals" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td><b>{{ gym.name }}</b><div class="muted small">{{ gym.city || 'No city given' }}</div></td>
              <td class="right muted small nowrap">Signed up {{ date(gym.createdAt) }}</td>
            </tr>
          </tbody>
        </table></div>
      </div>
      <div class="card flush">
        <div class="card-head"><h2><Icon name="clock" />Trials ending in 7 days</h2></div>
        <EmptyState v-if="!data.trialsEnding.length" compact icon="clock" title="No trials end this week" text="Gyms close to the end of their trial are listed here so you can follow up." />
        <div v-else class="table-wrap narrow"><table>
          <tbody>
            <tr v-for="gym in data.trialsEnding" :key="gym.id" class="link" @click="$router.push(`/gyms/${gym.id}`)">
              <td><b>{{ gym.name }}</b></td>
              <td class="right muted small nowrap">Ends {{ date(gym.trialEndsOn) }}</td>
            </tr>
          </tbody>
        </table></div>
      </div>
    </div>

    <div class="section-title">Platform health</div>
    <div class="grid c2" style="align-items: start">
      <div class="card flush">
        <div class="card-head"><h2><Icon name="layers" />Subscriptions by state</h2></div>
        <div v-for="state in STATES" :key="state" class="share">
          <span class="who-row"><StatusBadge :status="state" /></span>
          <span class="bar" :class="tone(state) || 'neutral'" aria-hidden="true"><i :style="{ width: ((data.subscriptionStates[state] ?? 0) / stateTotal) * 100 + '%' }"></i></span>
          <b class="num">{{ data.subscriptionStates[state] ?? 0 }}</b>
        </div>
        <p class="muted small" style="padding: 10px 18px">Counts gyms that are active on the platform.</p>
      </div>
      <div class="card flush">
        <div class="card-head"><h2><Icon name="activity" />Recent activity</h2><RouterLink to="/audit" class="small">View all ›</RouterLink></div>
        <EmptyState v-if="!data.recentActivity.length" compact icon="activity" title="Nothing has happened yet" />
        <div v-else class="table-wrap narrow"><table>
          <tbody>
            <tr v-for="entry in data.recentActivity" :key="entry.id">
              <td>{{ entry.summary }}<div class="muted small">{{ entry.actorName }}</div></td>
              <td class="right muted small nowrap">{{ dateTime(entry.createdAt) }}</td>
            </tr>
          </tbody>
        </table></div>
      </div>
    </div>
  </div>
</template>
