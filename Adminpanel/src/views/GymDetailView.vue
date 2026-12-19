<script setup lang="ts">
import { computed, inject, reactive, ref } from 'vue'
import { useRoute } from 'vue-router'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import InviteLink from '../components/InviteLink.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { CYCLES, date, dateTime, label, money } from '../lib/format'
import { toast } from '../lib/toast'
import { button, buttonSm, errorNotice, ghostDanger, ghostDangerSm, ghostSm, hint, input, kvRow, labelCls, primary, primarySm, table, tableWrap, td, textarea, th, tr, chip, warnNotice } from '../lib/ui'
import { useAction, useLoad } from '../lib/useLoad'

const id = useRoute().params.id as string
const refreshPending = inject<() => void>('refreshPending', () => {})
const { data: gym, loading, error, reload } = useLoad(() => api(`/platform/gyms/${id}`))
const { data: plans } = useLoad(async () => (await api<any[]>('/platform/plans')).filter((p) => p.status === 'live'))
const { data: activity, reload: reloadActivity } = useLoad(() => api(`/platform/audit`, { query: { tenantId: id, limit: 20 } }))

const sub = computed(() => gym.value?.subscription)
const owner = computed(() => gym.value?.owners[0])
const inviteToken = ref('')

const ACCESS: Record<string, string> = {
  full: 'Staff and members can use everything.',
  read_only: 'People can sign in and see their data, but cannot add or change anything until the gym pays.',
  blocked: 'Nobody at this gym can sign in.',
}

/** One dialog serves every action; `kind` decides its fields and what it calls. */
type Kind = 'reject' | 'suspend' | 'reactivate' | 'close' | 'approve' | 'invite' | 'plan' | 'trial' | 'cancel' | 'resume' | 'invoice' | 'pay' | 'void' | 'edit'
const DIALOGS: Record<Kind, { title: string; confirm: string; danger?: boolean; reason?: string; text?: string }> = {
  approve: { title: 'Approve this gym?', confirm: 'Approve', text: 'The gym becomes active, its trial starts today, and you get an invite link for the owner.' },
  reject: { title: 'Reject this sign-up?', confirm: 'Reject', danger: true, reason: 'Why is it being rejected?' },
  suspend: { title: 'Suspend this gym?', confirm: 'Suspend', danger: true, reason: 'Reason for suspension', text: 'Nobody at the gym will be able to sign in until you reactivate it. Its data is kept.' },
  reactivate: { title: 'Reactivate this gym?', confirm: 'Reactivate', text: 'Access returns according to its subscription.' },
  close: { title: 'Close this gym permanently?', confirm: 'Close gym', danger: true, reason: 'Reason for closing', text: 'A closed gym cannot be reopened from this panel.' },
  invite: { title: 'Create a new invite link?', confirm: 'Create link', text: 'Any earlier link stops working.' },
  plan: { title: 'Change plan', confirm: 'Change plan' },
  trial: { title: 'Extend trial', confirm: 'Extend trial' },
  cancel: { title: 'Cancel this subscription?', confirm: 'Cancel subscription', danger: true, reason: 'Reason for cancelling' },
  resume: { title: 'Keep this subscription?', confirm: 'Keep subscription', text: 'The scheduled cancellation is withdrawn.' },
  invoice: { title: 'Issue the next invoice?', confirm: 'Issue invoice' },
  pay: { title: 'Record a payment', confirm: 'Mark as paid' },
  void: { title: 'Void this invoice?', confirm: 'Void invoice', danger: true, reason: 'Reason for voiding' },
  edit: { title: 'Edit gym details', confirm: 'Save' },
}
const DONE: Record<Kind, string> = {
  approve: 'Gym approved', reject: 'Sign-up rejected', suspend: 'Gym suspended', reactivate: 'Gym reactivated', close: 'Gym closed',
  invite: 'New invite link created', plan: 'Plan changed', trial: 'Trial extended', cancel: 'Subscription cancelled', resume: 'Subscription kept',
  invoice: 'Invoice issued', pay: 'Invoice marked paid', void: 'Invoice voided', edit: 'Gym details updated',
}
const dialog = ref<Kind | null>(null)
const form = reactive({
  reason: '', planId: '', cycle: 'monthly', days: 7, method: 'upi', reference: '', invoice: null as any,
  name: '', legalName: '', gstin: '', phone: '', email: '', address: '', city: '', state: '', notes: '',
})
const { busy, error: actionError, run } = useAction()

function open(kind: Kind, invoice?: any) {
  actionError.value = ''
  Object.assign(form, { reason: '', reference: '', method: 'upi', days: 7, invoice: invoice ?? null })
  if (kind === 'plan' && sub.value) Object.assign(form, { planId: sub.value.planId, cycle: sub.value.cycle })
  if (kind === 'edit' && gym.value) {
    for (const key of ['name', 'legalName', 'gstin', 'phone', 'email', 'address', 'city', 'state', 'notes'] as const) {
      form[key] = (key === 'phone' ? gym.value.phone?.replace('+91', '') : gym.value[key]) ?? ''
    }
  }
  dialog.value = kind
}

async function confirm() {
  const kind = dialog.value!
  const gymPath = `/platform/gyms/${id}`
  const reason = { reason: form.reason }
  let result: any
  const ok = await run(async () => {
    switch (kind) {
      case 'approve': result = await api(`${gymPath}/approve`, { method: 'POST' }); break
      case 'reject': await api(`${gymPath}/reject`, { body: reason }); break
      case 'suspend': await api(`${gymPath}/suspend`, { body: reason }); break
      case 'reactivate': await api(`${gymPath}/reactivate`, { method: 'POST' }); break
      case 'close': await api(`${gymPath}/close`, { body: reason }); break
      case 'invite': result = await api(`${gymPath}/invite`, { method: 'POST' }); break
      case 'plan': await api(`${gymPath}/subscription/change-plan`, { body: { planId: form.planId, cycle: form.cycle } }); break
      case 'trial': await api(`${gymPath}/subscription/extend-trial`, { body: { days: form.days } }); break
      case 'cancel': await api(`${gymPath}/subscription/cancel`, { body: reason }); break
      case 'resume': await api(`${gymPath}/subscription/resume`, { method: 'POST' }); break
      case 'invoice': await api(`${gymPath}/invoices`, { method: 'POST' }); break
      case 'pay': await api(`/platform/invoices/${form.invoice.id}/mark-paid`, { body: { method: form.method, reference: form.reference.trim() || undefined } }); break
      case 'void': await api(`/platform/invoices/${form.invoice.id}/void`, { body: reason }); break
      case 'edit': {
        const body: Record<string, string> = {}
        for (const key of ['name', 'legalName', 'gstin', 'phone', 'email', 'address', 'city', 'state', 'notes'] as const) {
          if (form[key].trim()) body[key] = form[key].trim()
        }
        await api(gymPath, { method: 'PATCH', body })
      }
    }
  })
  if (!ok) return
  dialog.value = null
  if (result?.inviteToken) inviteToken.value = result.inviteToken
  toast(DONE[kind])
  await Promise.all([reload(), reloadActivity()])
  refreshPending()
}
</script>

<template>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="detail" />
  <div v-else-if="gym" class="space-y-5">
    <PageHeader :title="gym.name" icon="building" :back="{ to: '/gyms', label: 'Gyms' }">
      <template #badges><StatusBadge :status="gym.status" /></template>
      {{ [gym.city, gym.state].filter(Boolean).join(', ') || 'No location' }} · Joined {{ date(gym.createdAt) }} · {{ gym.source === 'self_signup' ? 'Signed up online' : 'Onboarded by staff' }}
      <template v-if="can.manageGyms()" #actions>
        <button v-if="can.managePlatform() && ['active', 'suspended'].includes(gym.status)" :class="ghostDanger" type="button" @click="open('close')"><Icon name="ban" :size="16" />Close gym</button>
        <button :class="button" type="button" @click="open('edit')"><Icon name="edit" :size="16" />Edit details</button>
        <button v-if="gym.status === 'active'" :class="button" type="button" @click="open('suspend')"><Icon name="lock" :size="16" />Suspend</button>
        <button v-if="gym.status === 'suspended'" :class="primary" type="button" @click="open('reactivate')"><Icon name="power" :size="16" />Reactivate</button>
        <template v-if="gym.status === 'pending_approval'">
          <button :class="button" type="button" @click="open('reject')"><Icon name="x" :size="16" />Reject</button>
          <button :class="primary" type="button" @click="open('approve')"><Icon name="check" :size="16" />Approve</button>
        </template>
      </template>
    </PageHeader>

    <p v-if="gym.statusReason && gym.status !== 'active'" :class="`${warnNotice} flex items-center gap-2`"><Icon name="info" :size="16" /><span>{{ label(gym.status) }}: {{ gym.statusReason }}</span></p>
    <Panel v-if="inviteToken" title="Owner invite link"><div class="p-4 sm:p-5"><InviteLink :token="inviteToken" /></div></Panel>

    <div class="grid items-start gap-4 lg:grid-cols-2">
      <Panel title="Subscription">
        <template #action><StatusBadge v-if="sub" :status="sub.state" /></template>
        <EmptyState v-if="!sub" compact icon="layers" title="No subscription" />
        <template v-else>
          <dl>
            <div :class="kvRow"><dt class="text-sm text-muted">Plan</dt><dd class="text-sm"><b>{{ sub.plan.name }}</b> · {{ label(sub.cycle) }}</dd></div>
            <div :class="kvRow"><dt class="text-sm text-muted">Price</dt><dd class="text-sm tabular-nums">{{ money(sub.cyclePricePaise) }} per cycle, before tax</dd></div>
            <div :class="kvRow"><dt class="text-sm text-muted">Trial</dt><dd class="text-sm">{{ sub.trialEndsOn ? `Ends ${date(sub.trialEndsOn)}` : 'Starts when the gym is approved' }}</dd></div>
            <div :class="kvRow"><dt class="text-sm text-muted">Paid period</dt><dd class="text-sm">{{ sub.currentPeriodEnd ? `${date(sub.currentPeriodStart)} to ${date(sub.currentPeriodEnd)}` : 'Has not paid yet' }}</dd></div>
            <div v-if="sub.graceEndsOn" :class="kvRow"><dt class="text-sm text-muted">Grace ends</dt><dd class="text-sm">{{ date(sub.graceEndsOn) }}</dd></div>
            <div :class="kvRow"><dt class="text-sm text-muted">Access</dt><dd class="text-sm"><StatusBadge :status="gym.access" /><div class="mt-1 text-xs text-muted">{{ ACCESS[gym.access] }}</div></dd></div>
          </dl>
          <div v-if="can.manageBilling() && sub.state !== 'cancelled'" class="flex flex-wrap gap-2 border-t border-edge p-4 sm:px-5">
            <button :class="buttonSm" type="button" @click="open('invoice')"><Icon name="receipt" :size="14" />Issue invoice</button>
            <button :class="buttonSm" type="button" @click="open('plan')"><Icon name="layers" :size="14" />Change plan</button>
            <button v-if="['trialing', 'trial_expired'].includes(sub.state)" :class="buttonSm" type="button" @click="open('trial')"><Icon name="clock" :size="14" />Extend trial</button>
            <button v-if="sub.state === 'cancel_scheduled'" :class="buttonSm" type="button" @click="open('resume')">Keep subscription</button>
            <button v-else :class="ghostDangerSm" type="button" @click="open('cancel')">Cancel</button>
          </div>
        </template>
      </Panel>

      <Panel title="Owner and details">
        <dl>
          <div :class="kvRow"><dt class="text-sm text-muted">Owner</dt><dd class="text-sm"><b>{{ owner?.name ?? '–' }}</b></dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">Owner mobile</dt><dd class="text-sm tabular-nums">{{ owner?.phone ?? '–' }}</dd></div>
          <div :class="kvRow">
            <dt class="text-sm text-muted">Account</dt>
            <dd class="text-sm">
              <span v-if="owner?.acceptedAt">Set up {{ date(owner.acceptedAt) }}</span>
              <span v-else-if="owner?.inviteExpiresAt">Invite sent, not accepted (expires {{ date(owner.inviteExpiresAt) }})</span>
              <span v-else>Not invited yet</span>
              <button v-if="owner && !owner.acceptedAt && gym.status === 'active' && can.manageGyms()" :class="`${buttonSm} ml-2`" type="button" @click="open('invite')"><Icon name="link" :size="14" />New invite link</button>
            </dd>
          </div>
          <div :class="kvRow"><dt class="text-sm text-muted">Gym phone</dt><dd class="text-sm tabular-nums">{{ gym.phone ?? '–' }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">Gym email</dt><dd class="text-sm break-all">{{ gym.email ?? '–' }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">Legal name</dt><dd class="text-sm">{{ gym.legalName ?? '–' }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">GSTIN</dt><dd class="text-sm">{{ gym.gstin ?? '–' }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">Address</dt><dd class="text-sm">{{ gym.address ?? '–' }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">Branches</dt><dd class="text-sm">{{ gym.branches.map((b: any) => b.name).join(', ') }}</dd></div>
          <div :class="kvRow"><dt class="text-sm text-muted">People</dt><dd class="text-sm">{{ gym.people.member ?? 0 }} members · {{ gym.people.trainer ?? 0 }} trainers</dd></div>
          <div v-if="gym.notes" :class="kvRow"><dt class="text-sm text-muted">Notes</dt><dd class="text-sm whitespace-pre-wrap">{{ gym.notes }}</dd></div>
        </dl>
      </Panel>
    </div>

    <Panel title="Invoices">
      <template #action><span v-if="gym.invoices.length" :class="chip">{{ gym.invoices.length }}</span></template>
      <EmptyState v-if="!gym.invoices.length" compact icon="receipt" title="No invoices yet" text="The first is issued when the trial ends." />
      <div v-else :class="tableWrap">
        <table :class="table">
          <thead><tr><th :class="th">Number</th><th :class="th">Period</th><th :class="th">Due</th><th :class="`${th} text-right`">Total</th><th :class="th">Status</th><th :class="th"><span class="sr-only">Actions</span></th></tr></thead>
          <tbody>
            <tr v-for="inv in gym.invoices" :key="inv.id" :class="tr">
              <td :class="td"><b class="tabular-nums">{{ inv.number }}</b><div class="text-xs text-muted">{{ inv.planName }}</div></td>
              <td :class="`${td} whitespace-nowrap`">{{ date(inv.periodStart) }} to {{ date(inv.periodEnd) }}</td>
              <td :class="`${td} whitespace-nowrap`">{{ date(inv.dueOn) }}</td>
              <td :class="`${td} text-right tabular-nums`">{{ money(inv.totalPaise) }}<div class="text-xs text-muted">incl. {{ inv.taxPercent }}% GST</div></td>
              <td :class="td"><StatusBadge :status="inv.status" /><div v-if="inv.paidAt" class="mt-1 text-xs text-muted">{{ label(inv.paymentMethod) }} · {{ date(inv.paidAt) }}</div></td>
              <td :class="`${td} text-right whitespace-nowrap`">
                <span v-if="inv.status === 'open' && can.manageBilling()" class="inline-flex gap-2">
                  <button :class="primarySm" type="button" @click="open('pay', inv)"><Icon name="check" :size="14" />Mark paid</button>
                  <button :class="ghostSm" type="button" @click="open('void', inv)">Void</button>
                </span>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </Panel>

    <div class="grid items-start gap-4 lg:grid-cols-2">
      <Panel title="Subscription history">
        <EmptyState v-if="!gym.events.length" compact icon="clock" title="Nothing yet" />
        <ul v-else class="divide-y divide-edge">
          <li v-for="e in gym.events" :key="e.id" class="flex items-start justify-between gap-3 px-4 py-3 sm:px-5">
            <div class="min-w-0"><StatusBadge :status="e.toState" /><div class="mt-1 text-sm">{{ e.reason }}</div></div>
            <div class="shrink-0 text-right text-xs text-muted">{{ dateTime(e.createdAt) }}<div>{{ e.actor }}</div></div>
          </li>
        </ul>
      </Panel>
      <Panel title="Activity">
        <EmptyState v-if="!activity?.items.length" compact icon="activity" title="Nothing yet" />
        <ul v-else class="divide-y divide-edge">
          <li v-for="e in activity.items" :key="e.id" class="flex items-start justify-between gap-3 px-4 py-3 sm:px-5">
            <div class="min-w-0 text-sm">{{ e.summary }}</div>
            <div class="shrink-0 text-right text-xs text-muted">{{ dateTime(e.createdAt) }}<div>{{ e.actorName }}</div></div>
          </li>
        </ul>
      </Panel>
    </div>

    <AppDialog
      v-if="dialog"
      open
      :title="DIALOGS[dialog].title"
      :confirm-label="DIALOGS[dialog].confirm"
      :danger="DIALOGS[dialog].danger"
      :busy="busy"
      :error="actionError"
      :wide="dialog === 'edit'"
      @close="dialog = null"
      @confirm="confirm"
    >
      <p v-if="DIALOGS[dialog].text" class="text-muted">{{ DIALOGS[dialog].text }}</p>
      <label v-if="DIALOGS[dialog].reason" class="block">
        <span :class="labelCls">{{ DIALOGS[dialog].reason }}</span>
        <textarea v-model="form.reason" :class="`${textarea} mt-1.5`" required maxlength="500"></textarea>
      </label>

      <template v-if="dialog === 'cancel'">
        <p class="text-sm text-muted">{{ sub?.state === 'active' ? `The gym keeps access until ${date(sub.currentPeriodEnd)}, then the subscription ends.` : 'The subscription ends now and open invoices are voided.' }}</p>
      </template>

      <template v-if="dialog === 'invoice'">
        <p class="text-sm text-muted">Bills the period after {{ date(sub?.currentPeriodEnd ?? sub?.trialEndsOn) }} at {{ money(sub?.cyclePricePaise) }} plus GST. Invoices are also issued automatically by the daily billing run.</p>
      </template>

      <template v-if="dialog === 'plan'">
        <label class="block"><span :class="labelCls">Plan</span>
          <select v-model="form.planId" :class="`${input} mt-1.5`" required>
            <option v-for="p in plans ?? []" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.monthlyPricePaise) }}/month</option>
          </select>
        </label>
        <label class="block"><span :class="labelCls">Billing cycle</span>
          <select v-model="form.cycle" :class="`${input} mt-1.5`"><option v-for="c in CYCLES" :key="c.value" :value="c.value">{{ c.label }}</option></select>
        </label>
        <p class="text-xs text-muted">The new price applies from the next invoice. The period already paid for is not re-priced.</p>
      </template>

      <template v-if="dialog === 'trial'">
        <label class="block"><span :class="labelCls">Extra days</span><input v-model.number="form.days" :class="`${input} mt-1.5`" type="number" min="1" max="365" required /></label>
        <p class="text-xs text-muted">Counted from the current trial end, or from today if the trial has already ended. An open invoice for the old date is voided.</p>
      </template>

      <template v-if="dialog === 'pay'">
        <p class="text-sm">Invoice <b>{{ form.invoice.number }}</b> for <b>{{ money(form.invoice.totalPaise) }}</b></p>
        <label class="block"><span :class="labelCls">How was it paid?</span>
          <select v-model="form.method" :class="`${input} mt-1.5`">
            <option value="upi">UPI</option><option value="bank_transfer">Bank transfer</option><option value="cash">Cash</option>
            <option value="cheque">Cheque</option><option value="card">Card</option><option value="other">Other</option>
          </select>
        </label>
        <label class="block"><span :class="labelCls">Reference</span><input v-model="form.reference" :class="`${input} mt-1.5`" maxlength="120" placeholder="UTR, cheque number…" /><small :class="hint">Optional, but it makes reconciliation easier.</small></label>
        <p class="text-xs text-muted">This cannot be undone here. The gym's paid period moves to {{ date(form.invoice.periodEnd) }}.</p>
      </template>

      <template v-if="dialog === 'edit'">
        <div class="grid gap-4 sm:grid-cols-2">
          <label class="block"><span :class="labelCls">Gym name</span><input v-model="form.name" :class="`${input} mt-1.5`" required maxlength="120" /></label>
          <label class="block"><span :class="labelCls">City</span><input v-model="form.city" :class="`${input} mt-1.5`" /></label>
          <label class="block"><span :class="labelCls">State</span><input v-model="form.state" :class="`${input} mt-1.5`" /></label>
          <label class="block"><span :class="labelCls">Phone</span><input v-model="form.phone" :class="`${input} mt-1.5`" inputmode="tel" /></label>
          <label class="block"><span :class="labelCls">Email</span><input v-model="form.email" :class="`${input} mt-1.5`" type="email" /></label>
          <label class="block"><span :class="labelCls">Legal name</span><input v-model="form.legalName" :class="`${input} mt-1.5`" /></label>
          <label class="block"><span :class="labelCls">GSTIN</span><input v-model="form.gstin" :class="`${input} mt-1.5`" maxlength="15" /></label>
          <label class="block sm:col-span-2"><span :class="labelCls">Address</span><textarea v-model="form.address" :class="`${textarea} mt-1.5`"></textarea></label>
          <label class="block sm:col-span-2"><span :class="labelCls">Internal notes</span><textarea v-model="form.notes" :class="`${textarea} mt-1.5`"></textarea></label>
        </div>
      </template>
    </AppDialog>
  </div>
</template>
