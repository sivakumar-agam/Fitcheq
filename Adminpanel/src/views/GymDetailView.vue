<script setup lang="ts">
import { computed, inject, reactive, ref } from 'vue'
import { useRoute } from 'vue-router'
import AppDialog from '../components/AppDialog.vue'
import InviteLink from '../components/InviteLink.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { CYCLES, date, dateTime, label, money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const id = useRoute().params.id as string
const refreshPending = inject<() => void>('refreshPending', () => {})
const { data: gym, loading, error, reload } = useLoad(() => api(`/platform/gyms/${id}`))
const { data: plans } = useLoad(async () => (await api<any[]>('/platform/plans')).filter((p) => p.status === 'live'))
const { data: activity, reload: reloadActivity } = useLoad(() => api(`/platform/audit`, { query: { tenantId: id, limit: 20 } }))

const sub = computed(() => gym.value?.subscription)
const owner = computed(() => gym.value?.owners[0])
const inviteToken = ref('')
const notice = ref('')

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
  notice.value = 'Done.'
  setTimeout(() => (notice.value = ''), 2500)
  await Promise.all([reload(), reloadActivity()])
  refreshPending()
}
</script>

<template>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="gym" class="stack">
    <div class="page-head" style="margin-bottom: 0">
      <div>
        <RouterLink to="/gyms" class="small">← Gyms</RouterLink>
        <div class="row" style="margin-top: 2px">
          <h1>{{ gym.name }}</h1>
          <StatusBadge :status="gym.status" />
        </div>
        <p class="muted">{{ [gym.city, gym.state].filter(Boolean).join(', ') || 'No location' }} · Joined {{ date(gym.createdAt) }} · {{ gym.source === 'self_signup' ? 'Signed up online' : 'Onboarded by staff' }}</p>
      </div>
      <div v-if="can.manageGyms()" class="row">
        <template v-if="gym.status === 'pending_approval'">
          <button class="btn primary" @click="open('approve')">Approve</button>
          <button class="btn" @click="open('reject')">Reject</button>
        </template>
        <button v-if="gym.status === 'active'" class="btn" @click="open('suspend')">Suspend</button>
        <button v-if="gym.status === 'suspended'" class="btn primary" @click="open('reactivate')">Reactivate</button>
        <button class="btn" @click="open('edit')">Edit details</button>
        <button v-if="can.managePlatform() && ['active', 'suspended'].includes(gym.status)" class="btn ghost" @click="open('close')">Close gym</button>
      </div>
    </div>

    <p v-if="notice" class="notice success" role="status">{{ notice }}</p>
    <p v-if="gym.statusReason && gym.status !== 'active'" class="notice warning">{{ label(gym.status) }}: {{ gym.statusReason }}</p>
    <div v-if="inviteToken" class="card stack">
      <h2>Owner invite link</h2>
      <InviteLink :token="inviteToken" />
    </div>

    <div class="grid c2">
      <div class="card stack">
        <div class="row between">
          <h2>Subscription</h2>
          <StatusBadge v-if="sub" :status="sub.state" />
        </div>
        <p v-if="!sub" class="muted">No subscription.</p>
        <template v-else>
          <dl class="kv">
            <dt>Plan</dt><dd><b>{{ sub.plan.name }}</b> · {{ label(sub.cycle) }}</dd>
            <dt>Price</dt><dd class="num">{{ money(sub.cyclePricePaise) }} per cycle, before tax</dd>
            <dt>Trial</dt><dd>{{ sub.trialEndsOn ? `Ends ${date(sub.trialEndsOn)}` : 'Starts when the gym is approved' }}</dd>
            <dt>Paid period</dt><dd>{{ sub.currentPeriodEnd ? `${date(sub.currentPeriodStart)} to ${date(sub.currentPeriodEnd)}` : 'Has not paid yet' }}</dd>
            <template v-if="sub.graceEndsOn"><dt>Grace ends</dt><dd>{{ date(sub.graceEndsOn) }}</dd></template>
            <dt>Access</dt><dd><StatusBadge :status="gym.access" /><div class="muted small">{{ ACCESS[gym.access] }}</div></dd>
          </dl>
          <div v-if="can.manageBilling() && sub.state !== 'cancelled'" class="row">
            <button class="btn sm" @click="open('invoice')">Issue invoice</button>
            <button class="btn sm" @click="open('plan')">Change plan</button>
            <button v-if="['trialing', 'trial_expired'].includes(sub.state)" class="btn sm" @click="open('trial')">Extend trial</button>
            <button v-if="sub.state === 'cancel_scheduled'" class="btn sm" @click="open('resume')">Keep subscription</button>
            <button v-else class="btn sm ghost" @click="open('cancel')">Cancel</button>
          </div>
        </template>
      </div>

      <div class="card stack">
        <h2>Owner and details</h2>
        <dl class="kv">
          <dt>Owner</dt><dd><b>{{ owner?.name ?? '–' }}</b></dd>
          <dt>Owner mobile</dt><dd class="num">{{ owner?.phone ?? '–' }}</dd>
          <dt>Account</dt>
          <dd>
            <span v-if="owner?.acceptedAt">Set up {{ date(owner.acceptedAt) }}</span>
            <span v-else-if="owner?.inviteExpiresAt">Invite sent, not accepted (expires {{ date(owner.inviteExpiresAt) }})</span>
            <span v-else>Not invited yet</span>
            <button v-if="owner && !owner.acceptedAt && gym.status === 'active' && can.manageGyms()" class="btn sm" style="margin-left: 8px" @click="open('invite')">New invite link</button>
          </dd>
          <dt>Gym phone</dt><dd class="num">{{ gym.phone ?? '–' }}</dd>
          <dt>Gym email</dt><dd>{{ gym.email ?? '–' }}</dd>
          <dt>Legal name</dt><dd>{{ gym.legalName ?? '–' }}</dd>
          <dt>GSTIN</dt><dd>{{ gym.gstin ?? '–' }}</dd>
          <dt>Address</dt><dd>{{ gym.address ?? '–' }}</dd>
          <dt>Branches</dt><dd>{{ gym.branches.map((b: any) => b.name).join(', ') }}</dd>
          <dt>People</dt><dd>{{ gym.people.member ?? 0 }} members · {{ gym.people.trainer ?? 0 }} trainers</dd>
          <template v-if="gym.notes"><dt>Notes</dt><dd style="white-space: pre-wrap">{{ gym.notes }}</dd></template>
        </dl>
      </div>
    </div>

    <div class="card flush">
      <div class="card-head"><h2>Invoices</h2></div>
      <p v-if="!gym.invoices.length" class="empty">No invoices yet. The first is issued when the trial ends.</p>
      <div v-else class="table-wrap">
        <table>
          <thead><tr><th>Number</th><th>Period</th><th>Due</th><th class="right">Total</th><th>Status</th><th></th></tr></thead>
          <tbody>
            <tr v-for="inv in gym.invoices" :key="inv.id">
              <td><b class="num">{{ inv.number }}</b><div class="muted small">{{ inv.planName }}</div></td>
              <td class="nowrap">{{ date(inv.periodStart) }} to {{ date(inv.periodEnd) }}</td>
              <td class="nowrap">{{ date(inv.dueOn) }}</td>
              <td class="right num">{{ money(inv.totalPaise) }}<div class="muted small">incl. {{ inv.taxPercent }}% GST</div></td>
              <td><StatusBadge :status="inv.status" /><div v-if="inv.paidAt" class="muted small">{{ label(inv.paymentMethod) }} · {{ date(inv.paidAt) }}</div></td>
              <td class="right nowrap">
                <template v-if="inv.status === 'open' && can.manageBilling()">
                  <button class="btn sm primary" @click="open('pay', inv)">Mark paid</button>
                  <button class="btn sm ghost" @click="open('void', inv)">Void</button>
                </template>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <div class="grid c2">
      <div class="card flush">
        <div class="card-head"><h2>Subscription history</h2></div>
        <p v-if="!gym.events.length" class="empty">Nothing yet.</p>
        <table v-else>
          <tbody>
            <tr v-for="e in gym.events" :key="e.id">
              <td><StatusBadge :status="e.toState" /><div class="small" style="margin-top: 4px">{{ e.reason }}</div></td>
              <td class="right muted small nowrap">{{ dateTime(e.createdAt) }}<div>{{ e.actor }}</div></td>
            </tr>
          </tbody>
        </table>
      </div>
      <div class="card flush">
        <div class="card-head"><h2>Activity</h2></div>
        <p v-if="!activity?.items.length" class="empty">Nothing yet.</p>
        <table v-else>
          <tbody>
            <tr v-for="e in activity.items" :key="e.id">
              <td>{{ e.summary }}</td>
              <td class="right muted small nowrap">{{ dateTime(e.createdAt) }}<div>{{ e.actorName }}</div></td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <AppDialog
      v-if="dialog"
      open
      :title="DIALOGS[dialog].title"
      :confirm-label="DIALOGS[dialog].confirm"
      :danger="DIALOGS[dialog].danger"
      :busy="busy"
      :error="actionError"
      @close="dialog = null"
      @confirm="confirm"
    >
      <p v-if="DIALOGS[dialog].text" class="muted">{{ DIALOGS[dialog].text }}</p>
      <label v-if="DIALOGS[dialog].reason" class="field">
        <span>{{ DIALOGS[dialog].reason }}</span>
        <textarea v-model="form.reason" class="input" required maxlength="500"></textarea>
      </label>

      <template v-if="dialog === 'cancel'">
        <p class="muted">{{ sub?.state === 'active' ? `The gym keeps access until ${date(sub.currentPeriodEnd)}, then the subscription ends.` : 'The subscription ends now and open invoices are voided.' }}</p>
      </template>

      <template v-if="dialog === 'invoice'">
        <p class="muted">Bills the period after {{ date(sub?.currentPeriodEnd ?? sub?.trialEndsOn) }} at {{ money(sub?.cyclePricePaise) }} plus GST. Invoices are also issued automatically by the daily billing run.</p>
      </template>

      <template v-if="dialog === 'plan'">
        <label class="field"><span>Plan</span>
          <select v-model="form.planId" class="input" required>
            <option v-for="p in plans ?? []" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.monthlyPricePaise) }}/month</option>
          </select>
        </label>
        <label class="field"><span>Billing cycle</span>
          <select v-model="form.cycle" class="input"><option v-for="c in CYCLES" :key="c.value" :value="c.value">{{ c.label }}</option></select>
        </label>
        <p class="muted small">The new price applies from the next invoice. The period already paid for is not re-priced.</p>
      </template>

      <template v-if="dialog === 'trial'">
        <label class="field"><span>Extra days</span><input v-model.number="form.days" class="input" type="number" min="1" max="365" required /></label>
        <p class="muted small">Counted from the current trial end, or from today if the trial has already ended. An open invoice for the old date is voided.</p>
      </template>

      <template v-if="dialog === 'pay'">
        <p>Invoice <b>{{ form.invoice.number }}</b> for <b>{{ money(form.invoice.totalPaise) }}</b></p>
        <label class="field"><span>How was it paid?</span>
          <select v-model="form.method" class="input">
            <option value="upi">UPI</option><option value="bank_transfer">Bank transfer</option><option value="cash">Cash</option>
            <option value="cheque">Cheque</option><option value="card">Card</option><option value="other">Other</option>
          </select>
        </label>
        <label class="field"><span>Reference</span><input v-model="form.reference" class="input" maxlength="120" placeholder="UTR, cheque number…" /><small>Optional, but it makes reconciliation easier.</small></label>
        <p class="muted small">This cannot be undone here. The gym's paid period moves to {{ date(form.invoice.periodEnd) }}.</p>
      </template>

      <template v-if="dialog === 'edit'">
        <div class="form-grid">
          <label class="field"><span>Gym name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
          <label class="field"><span>City</span><input v-model="form.city" class="input" /></label>
          <label class="field"><span>State</span><input v-model="form.state" class="input" /></label>
          <label class="field"><span>Phone</span><input v-model="form.phone" class="input" inputmode="tel" /></label>
          <label class="field"><span>Email</span><input v-model="form.email" class="input" type="email" /></label>
          <label class="field"><span>Legal name</span><input v-model="form.legalName" class="input" /></label>
          <label class="field"><span>GSTIN</span><input v-model="form.gstin" class="input" maxlength="15" /></label>
          <label class="field wide"><span>Address</span><textarea v-model="form.address" class="input"></textarea></label>
          <label class="field wide"><span>Internal notes</span><textarea v-model="form.notes" class="input"></textarea></label>
        </div>
      </template>
    </AppDialog>
  </div>
</template>
