<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import InviteLink from '../components/InviteLink.vue'
import PageHeader from '../components/PageHeader.vue'
import PlanEditor from '../components/PlanEditor.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { date, isoToday, label, money } from '../lib/format'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const route = useRoute()
const router = useRouter()
const id = route.params.id as string
const tab = ref(route.query.tab === 'plan' ? 'plan' : 'profile')
const { data: m, loading, error, reload } = useLoad(() => api(`/members/${id}`))
const { data: staff } = useLoad(async () => (can.viewStaff() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
const { data: feePlans } = useLoad(async () => (can.viewFees() ? (await api<any[]>('/fee-plans')).filter((p) => p.active) : []))

const editable = computed(() => can.manageMembers() && can.writable())
const dialog = ref<'edit' | 'pay' | 'weight' | 'archive' | null>(null)
const inviteToken = ref('')
const { busy, error: actionError, run } = useAction()

const form = reactive({ name: '', email: '', goal: '', heightCm: '' as number | '', idealWeightKg: '' as number | '', dietType: 'veg', trainerId: '', feePlanId: '', status: 'active', notes: '' })
const pay = reactive({ amountRupees: 0, method: 'upi', reference: '', months: '' as number | '' })
const weight = reactive({ kg: '' as number | '', onDate: isoToday() })

function open(kind: 'edit' | 'pay' | 'weight' | 'archive') {
  actionError.value = ''
  if (kind === 'edit' && m.value) {
    Object.assign(form, { name: m.value.name, email: m.value.email ?? '', goal: m.value.goal ?? '', heightCm: m.value.heightCm ?? '', idealWeightKg: m.value.idealWeightKg ?? '', dietType: m.value.dietType, trainerId: m.value.trainerId ?? '', feePlanId: m.value.feePlanId ?? '', status: m.value.status, notes: m.value.notes ?? '' })
  }
  if (kind === 'pay' && m.value) Object.assign(pay, { amountRupees: m.value.feePlan ? m.value.feePlan.pricePaise / 100 : 0, method: 'upi', reference: '', months: '' })
  if (kind === 'weight') Object.assign(weight, { kg: '', onDate: isoToday() })
  dialog.value = kind
}

async function confirm() {
  const kind = dialog.value!
  const ok = await run(async () => {
    if (kind === 'edit') {
      await api(`/members/${id}`, { method: 'PATCH', body: {
        name: form.name, ...(form.email ? { email: form.email } : {}), goal: form.goal, dietType: form.dietType, status: form.status, notes: form.notes,
        ...(form.heightCm ? { heightCm: form.heightCm } : {}), idealWeightKg: form.idealWeightKg || null,
        trainerId: form.trainerId || null, feePlanId: form.feePlanId || null,
      } })
    } else if (kind === 'pay') {
      await api(`/members/${id}/payments`, { body: { amountPaise: Math.round(pay.amountRupees * 100), method: pay.method, reference: pay.reference.trim() || undefined, months: pay.months || undefined } })
    } else if (kind === 'weight') {
      await api(`/members/${id}/weights`, { body: { weightKg: weight.kg, onDate: weight.onDate } })
    } else {
      await api(`/members/${id}`, { method: 'DELETE' })
    }
  })
  if (!ok) return
  dialog.value = null
  if (kind === 'archive') {
    toast('Member archived')
    return router.replace('/members')
  }
  toast(kind === 'pay' ? 'Payment recorded 🎉' : kind === 'weight' ? 'Weight logged' : 'Member details saved')
  await reload()
}

async function toggleLogin() {
  const enabling = !m.value.login.enabled
  if (await run(() => api(`/members/${id}/login`, { method: 'PUT', body: { enabled: enabling } }))) toast(enabling ? 'App login switched on' : 'App login switched off')
  await reload()
}
async function newInvite() {
  if (await run(async () => (inviteToken.value = (await api(`/members/${id}/invite`, { method: 'POST' })).inviteToken))) await reload()
}
</script>

<template>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="detail" />
  <div v-else-if="m" class="stack">
    <PageHeader :title="m.name" icon="user" :back="{ to: '/members', label: 'Members' }" style="margin-bottom: 0">
      <template #badges><span class="chip">#{{ m.memberNo }}</span><StatusBadge v-if="can.viewFees()" :status="m.fee" /><span v-if="m.status !== 'active'" class="chip">{{ label(m.status) }}</span></template>
      <span class="num">{{ m.phone }}{{ m.email ? ` · ${m.email}` : '' }}</span>
      <template v-if="editable || (can.coach() && can.writable())" #actions>
        <button class="btn" type="button" @click="open('weight')"><Icon name="scale" :size="16" />Log weight</button>
        <button v-if="editable" class="btn" type="button" @click="open('edit')"><Icon name="edit" :size="16" />Edit</button>
        <button v-if="editable && can.manageFees()" class="btn primary" type="button" @click="open('pay')"><Icon name="rupee" :size="16" />Record payment</button>
      </template>
    </PageHeader>
    <p v-if="actionError && !dialog" class="notice danger" role="alert">{{ actionError }}</p>
    <div v-if="inviteToken" class="card stack"><h2 class="card-title"><Icon name="link" />New invite link</h2><InviteLink :token="inviteToken" /></div>

    <div class="tabs" role="group" aria-label="Sections">
      <button class="tab" type="button" :aria-pressed="tab === 'profile'" @click="tab = 'profile'"><Icon name="user" :size="14" />Profile</button>
      <button v-if="can.coach() || can.viewStaff()" class="tab" type="button" :aria-pressed="tab === 'plan'" @click="tab = 'plan'"><Icon name="utensils" :size="14" />Diet and workout plan</button>
      <button v-if="can.viewFees()" class="tab" type="button" :aria-pressed="tab === 'payments'" @click="tab = 'payments'"><Icon name="receipt" :size="14" />Payments<span v-if="m.payments.length" class="count">{{ m.payments.length }}</span></button>
    </div>

    <PlanEditor v-if="tab === 'plan'" :member-id="id" />

    <div v-if="tab === 'profile'" class="grid c2" style="align-items: start">
      <div class="card stack">
        <h2 class="card-title"><Icon name="file" />Details</h2>
        <dl class="kv">
          <dt>Trainer</dt><dd>{{ m.trainer?.name ?? 'Unassigned' }}</dd>
          <dt>Diet</dt><dd>{{ m.dietType === 'veg' ? 'Vegetarian' : 'Non-vegetarian' }}</dd>
          <dt>Goal</dt><dd>{{ m.goal || '–' }}</dd>
          <dt>Joined</dt><dd>{{ date(m.joinedOn) }}</dd>
          <template v-if="can.viewFees()"><dt>Fee plan</dt><dd>{{ m.feePlan ? `${m.feePlan.name} · ${money(m.feePlan.pricePaise)}` : '–' }}</dd><dt>Paid until</dt><dd>{{ m.paidUntil ? date(m.paidUntil) : 'Never paid' }}</dd></template>
          <template v-if="m.notes"><dt>Notes</dt><dd style="white-space: pre-wrap">{{ m.notes }}</dd></template>
        </dl>
        <div v-if="editable" class="stack-sm">
          <h2 class="card-title" style="margin-top: 8px"><Icon name="device" />App access</h2>
          <p class="small muted"><span class="dot" :class="m.login.enabled ? 'success' : ''"></span> {{ m.login.accepted ? 'Has set a password.' : 'Has not set a password yet.' }} Login is <b>{{ m.login.enabled ? 'on' : 'off' }}</b>.</p>
          <div class="row" style="gap: 8px">
            <button class="btn sm" type="button" :disabled="busy" @click="toggleLogin"><Icon name="power" :size="14" />{{ m.login.enabled ? 'Switch login off' : 'Switch login on' }}</button>
            <button v-if="!m.login.accepted" class="btn sm" type="button" :disabled="busy" @click="newInvite"><Icon name="link" :size="14" />New invite link</button>
            <button class="btn sm ghost danger-text" type="button" @click="open('archive')"><Icon name="archive" :size="14" />Archive member</button>
          </div>
        </div>
      </div>
      <div class="card stack">
        <h2 class="card-title"><Icon name="scale" />Body</h2>
        <div class="mini">
          <div><div class="k">Height</div><div class="v">{{ m.heightCm ? `${m.heightCm} cm` : '–' }}</div></div>
          <div><div class="k">Weight now</div><div class="v">{{ m.currentWeightKg ? `${m.currentWeightKg} kg` : '–' }}</div></div>
          <div><div class="k">BMI</div><div class="v">{{ m.bmi ?? '–' }}</div></div>
          <div><div class="k">Ideal weight</div><div class="v">{{ m.idealWeightKg ? `${m.idealWeightKg} kg` : '–' }}</div></div>
        </div>
        <p v-if="m.healthyRangeKg" class="muted small">Healthy range for this height: {{ m.healthyRangeKg[0] }} to {{ m.healthyRangeKg[1] }} kg.</p>
        <h2 class="card-title" style="margin-top: 8px"><Icon name="activity" />Weight history</h2>
        <EmptyState v-if="!m.weights.length" compact icon="scale" title="No weights logged" text="Log a weight to start the history and work out the BMI." />
        <table v-else><tbody><tr v-for="w in m.weights.slice(0, 8)" :key="w.onDate"><td class="muted">{{ date(w.onDate) }}</td><td class="right num">{{ w.weightKg }} kg</td></tr></tbody></table>
      </div>
    </div>

    <div v-if="tab === 'payments'" class="card flush">
      <EmptyState v-if="!m.payments.length" icon="receipt" title="No payments recorded" text="Record a payment to move this member's paid-until date forward.">
        <button v-if="editable && can.manageFees()" class="btn primary" type="button" @click="open('pay')"><Icon name="rupee" :size="16" />Record payment</button>
      </EmptyState>
      <div v-else class="table-wrap"><table>
        <thead><tr><th>Paid on</th><th>Covers</th><th>Method</th><th class="right">Amount</th></tr></thead>
        <tbody><tr v-for="p in m.payments" :key="p.id"><td>{{ date(p.paidOn) }}</td><td class="nowrap">{{ date(p.periodStart) }} to {{ date(p.periodEnd) }}</td><td>{{ label(p.method) }}<div v-if="p.reference" class="muted small">{{ p.reference }}</div></td><td class="right num">{{ money(p.amountPaise) }}</td></tr></tbody>
      </table></div>
    </div>

    <AppDialog v-if="dialog" open :title="dialog === 'edit' ? 'Edit member' : dialog === 'pay' ? 'Record a payment' : dialog === 'weight' ? 'Log weight' : 'Archive this member?'" :confirm-label="dialog === 'archive' ? 'Archive' : 'Save'" :danger="dialog === 'archive'" :busy="busy" :error="actionError" @close="dialog = null" @confirm="confirm">
      <p v-if="dialog === 'archive'" class="muted">Their login is switched off and they leave your lists. Their history is kept.</p>
      <div v-if="dialog === 'edit'" class="form-grid">
        <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
        <label class="field"><span>Email</span><input v-model="form.email" class="input" type="email" /></label>
        <label class="field"><span>Height (cm)</span><input v-model.number="form.heightCm" class="input" type="number" min="50" max="260" /></label>
        <label class="field"><span>Ideal weight (kg)</span><input v-model.number="form.idealWeightKg" class="input" type="number" min="20" max="250" /><small>Leave empty to use BMI 21.5.</small></label>
        <label class="field"><span>Diet</span><select v-model="form.dietType" class="input"><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label>
        <label class="field"><span>Status</span><select v-model="form.status" class="input"><option value="active">Active</option><option value="frozen">Frozen</option></select></label>
        <label class="field"><span>Trainer</span><select v-model="form.trainerId" class="input"><option value="">Unassigned</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
        <label v-if="can.viewFees()" class="field"><span>Fee plan</span><select v-model="form.feePlanId" class="input"><option value="">None</option><option v-for="p in feePlans" :key="p.id" :value="p.id">{{ p.name }}</option></select></label>
        <label class="field wide"><span>Goal</span><input v-model="form.goal" class="input" maxlength="200" /></label>
        <label class="field wide"><span>Notes</span><textarea v-model="form.notes" class="input" maxlength="2000"></textarea></label>
      </div>
      <template v-if="dialog === 'pay'">
        <div class="form-grid">
          <label class="field"><span>Amount (₹)</span><input v-model.number="pay.amountRupees" class="input" type="number" min="1" step="1" required /></label>
          <label class="field"><span>Method</span><select v-model="pay.method" class="input"><option value="cash">Cash</option><option value="upi">UPI</option><option value="card">Card</option><option value="bank_transfer">Bank transfer</option><option value="cheque">Cheque</option><option value="other">Other</option></select></label>
          <label class="field"><span>Months covered</span><input v-model.number="pay.months" class="input" type="number" min="1" max="36" :placeholder="m.feePlan ? `${m.feePlan.months} (their plan)` : 'Required'" /></label>
          <label class="field"><span>Reference</span><input v-model="pay.reference" class="input" maxlength="120" placeholder="UPI ref, receipt no." /></label>
        </div>
        <p class="muted small">{{ m.paidUntil && m.paidUntil >= isoToday() ? `Still paid until ${date(m.paidUntil)}: the new period continues from there.` : 'The new period starts today.' }}</p>
      </template>
      <div v-if="dialog === 'weight'" class="form-grid">
        <label class="field"><span>Weight (kg)</span><input v-model.number="weight.kg" class="input" type="number" min="20" max="400" step="0.1" required /></label>
        <label class="field"><span>Date</span><input v-model="weight.onDate" class="input" type="date" :max="isoToday()" required /></label>
      </div>
    </AppDialog>
  </div>
</template>
