<script setup lang="ts">
import { ref, watch } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, money } from '../lib/format'
import { toast } from '../lib/toast'
import { button, chip, coachingControl, coachingIdle, coachingSelected, errorNotice, okNotice, table, tableWrap, td, th, trLink } from '../lib/ui'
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
    <template v-if="can.manageBilling()" #actions><button :class="button" type="button" :disabled="busy" @click="runLifecycle"><Icon name="refresh" :size="16" />{{ busy ? 'Running…' : 'Run billing check now' }}</button></template>
  </PageHeader>
  <p v-if="runError" :class="errorNotice" role="alert">{{ runError }}</p>
  <div v-if="result" :class="okNotice" role="status">
    <b>Checked {{ result.checked }} gyms.</b>
    <div class="mt-2 flex flex-wrap gap-1.5">
      <span :class="chip">{{ result.invoicesIssued }} invoices issued</span><span :class="chip">{{ result.trialsExpired }} trials ended</span><span :class="chip">{{ result.pastDue }} past due</span>
      <span :class="chip">{{ result.grace }} to grace</span><span :class="chip">{{ result.suspended }} suspended</span><span :class="chip">{{ result.cancelled }} cancelled</span>
    </div>
  </div>
  <div class="flex flex-wrap items-center gap-3 rounded-xl border border-edge bg-[#19191b] px-4 py-3 sm:px-5">
    <div class="flex flex-wrap gap-1" role="group" aria-label="Invoice status">
      <button v-for="s in [['open', 'Open'], ['paid', 'Paid'], ['void', 'Void'], ['', 'All']]" :key="s[0]" type="button" :aria-pressed="status === s[0]" :class="`${coachingControl} ${status === s[0] ? coachingSelected : coachingIdle}`" @click="status = s[0]">{{ s[1] }}</button>
    </div>
  </div>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-if="loading" kind="table" />
  <Panel v-else title="Invoices">
    <EmptyState v-if="data && !data.length" icon="receipt" :title="status ? `No ${status} invoices` : 'No invoices yet'" :text="status === 'open' ? 'Nothing is waiting to be paid.' : 'Invoices are issued automatically when a trial or a paid period ends.'" />
    <div v-else :class="tableWrap">
      <table :class="table">
        <thead><tr><th :class="th">Number</th><th :class="th">Gym</th><th :class="th">Period</th><th :class="th">Due</th><th :class="`${th} text-right`">Total</th><th :class="th">Status</th></tr></thead>
        <tbody>
          <tr v-for="inv in data" :key="inv.id" :class="trLink" @click="$router.push(`/gyms/${inv.tenantId}`)">
            <td :class="`${td} tabular-nums`"><b>{{ inv.number }}</b></td>
            <td :class="td">{{ inv.gymName }}<div class="text-xs text-muted">{{ inv.planName }}</div></td>
            <td :class="`${td} whitespace-nowrap`">{{ date(inv.periodStart) }} to {{ date(inv.periodEnd) }}</td>
            <td :class="`${td} whitespace-nowrap`">{{ date(inv.dueOn) }}</td>
            <td :class="`${td} text-right tabular-nums`">{{ money(inv.totalPaise) }}</td>
            <td :class="td"><StatusBadge :status="inv.status === 'open' && inv.dueOn < today ? 'overdue' : inv.status" /></td>
          </tr>
        </tbody>
      </table>
    </div>
  </Panel>
</template>
