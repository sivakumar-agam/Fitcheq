<script setup lang="ts">
import { ref } from 'vue'
import RemindDialog from '../components/RemindDialog.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, session } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api('/coaching/today'))
const remind = ref<any>(null)
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Today</h1>
      <p class="muted">Hello {{ session.me?.name.split(' ')[0] }}. Here is who needs you.</p>
    </div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="data" class="stack">
    <div class="grid c4">
      <div class="card stat"><div class="label">Came today</div><div class="value">{{ data.came.length }}</div></div>
      <div class="card stat"><div class="label">Away 3+ days</div><div class="value">{{ data.away.length }}</div></div>
      <div class="card stat"><div class="label">No plan for the next 3 days</div><div class="value">{{ data.missingPlans.length }}</div></div>
      <div class="card stat"><div class="label">At risk</div><div class="value">{{ data.counts.at_risk }}</div></div>
    </div>
    <div class="grid c2">
      <div class="card flush">
        <div class="card-head"><h2>Away, chase them</h2></div>
        <p v-if="!data.away.length" class="empty">Nobody has been away for 3 days.</p>
        <table v-else><tbody>
          <tr v-for="c in data.away" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)">
            <td><b>{{ c.name }}</b><div class="muted small">{{ c.daysAway }} days away</div></td>
            <td><StatusBadge :status="c.status" /></td>
            <td class="right"><button class="btn sm" @click.stop="remind = c">Remind</button></td>
          </tr>
        </tbody></table>
      </div>
      <div class="card flush">
        <div class="card-head"><h2>Plan needed</h2></div>
        <p v-if="!data.missingPlans.length" class="empty">Every client has meals planned.</p>
        <table v-else><tbody>
          <tr v-for="c in data.missingPlans" :key="c.id" class="link" @click="$router.push(`/members/${c.id}?tab=plan`)">
            <td><b>{{ c.name }}</b></td>
            <td class="right"><RouterLink :to="`/members/${c.id}?tab=plan`" class="btn sm" @click.stop>Plan now</RouterLink></td>
          </tr>
        </tbody></table>
      </div>
    </div>
    <div class="card flush">
      <div class="card-head"><h2>Came today</h2></div>
      <p v-if="!data.came.length" class="empty">Nobody has marked a workout done yet today.</p>
      <table v-else><tbody>
        <tr v-for="c in data.came" :key="c.id" class="link" @click="$router.push(`/members/${c.id}`)"><td><b>{{ c.name }}</b></td></tr>
      </tbody></table>
    </div>
  </div>
  <RemindDialog :client="remind" @close="remind = null" @sent="reload" />
</template>
