<script setup lang="ts">
import { ref } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import RemindDialog from '../components/RemindDialog.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, session } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api('/coaching/today'))
const remind = ref<any>(null)
const day = new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'short' })
</script>

<template>
  <PageHeader hero title="Today" icon="calendar" :description="`${day} · Hello ${session.me?.name.split(' ')[0]}. Here is who needs you.`" />
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="stack"><Skeleton kind="kpi" /><Skeleton kind="cards" :rows="2" /></div>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <div class="kpi good"><span class="tile"><Icon name="check" /></span><div class="label">Came today</div><div class="value num">{{ data.came.length }}</div><div class="hint">marked a workout done</div></div>
      <div class="kpi" :class="data.away.length ? 'warn' : ''"><span class="tile"><Icon name="clock" /></span><div class="label">Away 3+ days</div><div class="value num">{{ data.away.length }}</div><div class="hint">send them a reminder</div></div>
      <div class="kpi" :class="data.missingPlans.length ? 'info' : ''"><span class="tile"><Icon name="utensils" /></span><div class="label">No plan for the next 3 days</div><div class="value num">{{ data.missingPlans.length }}</div><div class="hint">plan their meals</div></div>
      <div class="kpi" :class="data.counts.at_risk ? 'bad' : ''"><span class="tile"><Icon name="alert" /></span><div class="label">At risk</div><div class="value num">{{ data.counts.at_risk }}</div><div class="hint">this week</div></div>
    </div>
    <div class="grid c2" style="align-items: start">
      <div class="card flush">
        <div class="card-head"><h2><Icon name="send" />Away, chase them</h2><span v-if="data.away.length" class="chip">{{ data.away.length }}</span></div>
        <EmptyState v-if="!data.away.length" compact icon="check" title="Nobody has been away for 3 days" text="Everyone has shown up recently. Nice work 💪" />
        <div v-else class="table-wrap narrow"><table><tbody>
          <tr v-for="c in data.away" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)">
            <td><b>{{ c.name }}</b><div class="muted small">{{ c.daysAway }} days away</div></td>
            <td><StatusBadge :status="c.status" /></td>
            <td class="right"><button class="btn sm" type="button" @click.stop="remind = c"><Icon name="send" :size="14" />Remind</button></td>
          </tr>
        </tbody></table></div>
      </div>
      <div class="card flush">
        <div class="card-head"><h2><Icon name="utensils" />Plan needed</h2><span v-if="data.missingPlans.length" class="chip">{{ data.missingPlans.length }}</span></div>
        <EmptyState v-if="!data.missingPlans.length" compact icon="check" title="Every client has meals planned" text="The next three days are covered." />
        <div v-else class="table-wrap narrow"><table><tbody>
          <tr v-for="c in data.missingPlans" :key="c.id" class="link" @click="$router.push(`/members/${c.id}?tab=plan`)">
            <td><b>{{ c.name }}</b></td>
            <td class="right"><RouterLink :to="`/members/${c.id}?tab=plan`" class="btn sm" @click.stop>Plan now<Icon name="chevron-right" :size="14" /></RouterLink></td>
          </tr>
        </tbody></table></div>
      </div>
    </div>
    <div class="card flush">
      <div class="card-head"><h2><Icon name="dumbbell" />Came today</h2><span v-if="data.came.length" class="chip">{{ data.came.length }}</span></div>
      <EmptyState v-if="!data.came.length" compact icon="dumbbell" title="Nobody has marked a workout done yet today" text="Clients appear here as they finish their workout." />
      <div v-else class="table-wrap narrow"><table><tbody>
        <tr v-for="c in data.came" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)"><td><b>{{ c.name }}</b></td><td class="right muted"><Icon name="chevron-right" :size="16" /></td></tr>
      </tbody></table></div>
    </div>
  </div>
  <RemindDialog :client="remind" @close="remind = null" @sent="reload" />
</template>
