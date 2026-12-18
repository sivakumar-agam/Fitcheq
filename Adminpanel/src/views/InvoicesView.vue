<script setup lang="ts">
import { ref, watch } from 'vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const status = ref('open')
const { data, loading, error, reload } = useLoad(() => api<any[]>('/platform/invoices', { query: { status: status.value } }))
watch(status, reload)
const today = new Date().toLocaleDateString('en-CA')

const { busy, error: runError, run } = useAction()
const result = ref<Record<string, number> | null>(null)
function runLifecycle() {
  return run(async () => {
    result.value = await api('/platform/billing/run-lifecycle', { method: 'POST' })
    await reload()
  })
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Invoices</h1>
      <p class="muted">What gyms owe Fitcheq and what they have paid. Open a gym to record a payment.</p>
    </div>
    <button v-if="can.manageBilling()" class="btn" :disabled="busy" @click="runLifecycle">{{ busy ? 'Running…' : 'Run billing check now' }}</button>
  </div>
  <div class="stack">
    <p v-if="runError" class="notice danger">{{ runError }}</p>
    <p v-if="result" class="notice success">
      Checked {{ result.checked }} gyms: {{ result.invoicesIssued }} invoices issued, {{ result.trialsExpired }} trials ended,
      {{ result.pastDue }} moved to past due, {{ result.grace }} to grace, {{ result.suspended }} suspended, {{ result.cancelled }} cancelled.
    </p>
    <div class="tabs">
      <button v-for="s in [['open', 'Open'], ['paid', 'Paid'], ['void', 'Void'], ['', 'All']]" :key="s[0]" class="tab" :aria-pressed="status === s[0]" @click="status = s[0]">{{ s[1] }}</button>
    </div>
    <p v-if="error" class="notice danger">{{ error }}</p>
    <div class="card flush">
      <p v-if="loading" class="empty">Loading…</p>
      <p v-else-if="data && !data.length" class="empty">No {{ status }} invoices.</p>
      <div v-else class="table-wrap">
        <table>
          <thead><tr><th>Number</th><th>Gym</th><th>Period</th><th>Due</th><th class="right">Total</th><th>Status</th></tr></thead>
          <tbody>
            <tr v-for="inv in data" :key="inv.id" class="link" @click="$router.push(`/gyms/${inv.tenantId}`)">
              <td class="num"><b>{{ inv.number }}</b></td>
              <td>{{ inv.gymName }}<div class="muted small">{{ inv.planName }}</div></td>
              <td class="nowrap">{{ date(inv.periodStart) }} to {{ date(inv.periodEnd) }}</td>
              <td class="nowrap">{{ date(inv.dueOn) }}</td>
              <td class="right num">{{ money(inv.totalPaise) }}</td>
              <td><StatusBadge :status="inv.status === 'open' && inv.dueOn < today ? 'overdue' : inv.status" /></td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>
