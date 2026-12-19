<script setup lang="ts">
import { ref, watch } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, money } from '../lib/format'
import { toast } from '../lib/toast'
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
    toast('Billing check finished')
    await reload()
  })
}
</script>

<template>
  <PageHeader title="Invoices" eyebrow="Billing" icon="receipt" description="What gyms owe Fitcheq and what they have paid. Open a gym to record a payment.">
    <template v-if="can.manageBilling()" #actions><button class="btn" type="button" :disabled="busy" @click="runLifecycle"><Icon name="refresh" :size="16" />{{ busy ? 'Running…' : 'Run billing check now' }}</button></template>
  </PageHeader>
  <div class="stack">
    <p v-if="runError" class="notice danger" role="alert">{{ runError }}</p>
    <div v-if="result" class="notice success" role="status">
      <b>Checked {{ result.checked }} gyms.</b>
      <div class="row" style="gap: 6px; margin-top: 6px">
        <span class="chip">{{ result.invoicesIssued }} invoices issued</span><span class="chip">{{ result.trialsExpired }} trials ended</span><span class="chip">{{ result.pastDue }} past due</span>
        <span class="chip">{{ result.grace }} to grace</span><span class="chip">{{ result.suspended }} suspended</span><span class="chip">{{ result.cancelled }} cancelled</span>
      </div>
    </div>
    <div class="toolbar">
      <div class="tabs" role="group" aria-label="Invoice status">
        <button v-for="s in [['open', 'Open'], ['paid', 'Paid'], ['void', 'Void'], ['', 'All']]" :key="s[0]" class="tab" type="button" :aria-pressed="status === s[0]" @click="status = s[0]">{{ s[1] }}</button>
      </div>
    </div>
    <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
    <Skeleton v-if="loading" kind="table" />
    <div v-else class="card flush">
      <EmptyState v-if="data && !data.length" icon="receipt" :title="status ? `No ${status} invoices` : 'No invoices yet'" :text="status === 'open' ? 'Nothing is waiting to be paid.' : 'Invoices are issued automatically when a trial or a paid period ends.'" />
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
