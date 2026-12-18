<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const { data: plans, loading, error, reload } = useLoad(() => api<any[]>('/platform/plans'))
const { busy, error: saveError, run } = useAction()
const editing = ref<string | null>(null) // plan id, or 'new'
const blankForm = () => ({
  code: '', name: '', description: '', status: 'draft', isPublic: true, sortOrder: 10,
  priceRupees: 0, setupRupees: 0, quarterly: 5, halfYearly: 10, annual: 20, trialDays: 14,
  maxMembers: '' as number | '', maxBranches: '' as number | '', maxStaff: '' as number | '', features: '',
})
const form = reactive(blankForm())

function open(plan?: any) {
  saveError.value = ''
  Object.assign(form, blankForm())
  if (plan) {
    Object.assign(form, {
      code: plan.code, name: plan.name, description: plan.description, status: plan.status, isPublic: plan.isPublic, sortOrder: plan.sortOrder,
      priceRupees: plan.monthlyPricePaise / 100, setupRupees: plan.setupFeePaise / 100,
      quarterly: plan.cycleDiscounts.quarterly ?? 0, halfYearly: plan.cycleDiscounts.half_yearly ?? 0, annual: plan.cycleDiscounts.annual ?? 0,
      trialDays: plan.trialDays, maxMembers: plan.maxMembers ?? '', maxBranches: plan.maxBranches ?? '', maxStaff: plan.maxStaff ?? '',
      features: plan.features.join('\n'),
    })
  }
  editing.value = plan?.id ?? 'new'
}

const limit = (v: number | '') => (v === '' ? null : v)
async function save() {
  const body = {
    name: form.name, description: form.description, status: form.status, isPublic: form.isPublic, sortOrder: form.sortOrder,
    monthlyPricePaise: Math.round(form.priceRupees * 100), setupFeePaise: Math.round(form.setupRupees * 100),
    cycleDiscounts: { quarterly: form.quarterly, half_yearly: form.halfYearly, annual: form.annual },
    trialDays: form.trialDays, maxMembers: limit(form.maxMembers), maxBranches: limit(form.maxBranches), maxStaff: limit(form.maxStaff),
    features: form.features.split('\n').map((f) => f.trim()).filter(Boolean),
  }
  const ok = await run(() =>
    editing.value === 'new'
      ? api('/platform/plans', { body: { code: form.code, ...body } })
      : api(`/platform/plans/${editing.value}`, { method: 'PATCH', body }),
  )
  if (ok) {
    editing.value = null
    await reload()
  }
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Plans</h1>
      <p class="muted">What gyms can subscribe to. Only live plans can be chosen; public ones also show on the website.</p>
    </div>
    <button v-if="can.managePlatform()" class="btn primary" @click="open()">New plan</button>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else class="grid c2" style="grid-template-columns: repeat(auto-fit, minmax(290px, 1fr))">
    <div v-for="plan in plans" :key="plan.id" class="card stack">
      <div class="row between">
        <div><h2 style="font-size: 17px">{{ plan.name }}</h2><span class="muted small">{{ plan.code }}{{ plan.isPublic ? '' : ' · hidden from website' }}</span></div>
        <StatusBadge :status="plan.status" />
      </div>
      <div><span style="font-size: 26px; font-weight: 700" class="num">{{ money(plan.monthlyPricePaise) }}</span> <span class="muted">/ month + GST</span></div>
      <p class="muted">{{ plan.description }}</p>
      <dl class="kv" style="grid-template-columns: 120px 1fr">
        <dt>Trial</dt><dd>{{ plan.trialDays }} days</dd>
        <dt>Members</dt><dd>{{ plan.maxMembers ?? 'Unlimited' }}</dd>
        <dt>Branches</dt><dd>{{ plan.maxBranches ?? 'Unlimited' }}</dd>
        <dt>Staff</dt><dd>{{ plan.maxStaff ?? 'Unlimited' }}</dd>
        <dt>Discounts</dt><dd>{{ plan.cycleDiscounts.quarterly ?? 0 }}% / {{ plan.cycleDiscounts.half_yearly ?? 0 }}% / {{ plan.cycleDiscounts.annual ?? 0 }}% <span class="muted small">(3, 6, 12 months)</span></dd>
        <dt>Setup fee</dt><dd>{{ plan.setupFeePaise ? money(plan.setupFeePaise) : 'None' }}</dd>
      </dl>
      <ul style="margin: 0; padding-left: 18px" class="muted"><li v-for="f in plan.features" :key="f">{{ f }}</li></ul>
      <div class="row between" style="margin-top: auto">
        <span class="muted small">{{ plan.gymCount }} gym{{ plan.gymCount === 1 ? '' : 's' }} on this plan</span>
        <button v-if="can.managePlatform()" class="btn sm" @click="open(plan)">Edit</button>
      </div>
    </div>
  </div>

  <AppDialog v-if="editing" open :title="editing === 'new' ? 'New plan' : 'Edit plan'" confirm-label="Save plan" :busy="busy" :error="saveError" @close="editing = null" @confirm="save">
    <div class="form-grid">
      <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="80" /></label>
      <label class="field"><span>Code</span><input v-model="form.code" class="input" required :disabled="editing !== 'new'" pattern="[a-z][a-z0-9_-]+" /><small>Lowercase, cannot be changed later.</small></label>
      <label class="field wide"><span>Description</span><input v-model="form.description" class="input" maxlength="500" /></label>
      <label class="field"><span>Monthly price (₹)</span><input v-model.number="form.priceRupees" class="input" type="number" min="0" step="1" required /></label>
      <label class="field"><span>Setup fee (₹)</span><input v-model.number="form.setupRupees" class="input" type="number" min="0" step="1" required /></label>
      <label class="field"><span>Quarterly discount %</span><input v-model.number="form.quarterly" class="input" type="number" min="0" max="90" required /></label>
      <label class="field"><span>Half-yearly discount %</span><input v-model.number="form.halfYearly" class="input" type="number" min="0" max="90" required /></label>
      <label class="field"><span>Annual discount %</span><input v-model.number="form.annual" class="input" type="number" min="0" max="90" required /></label>
      <label class="field"><span>Trial days</span><input v-model.number="form.trialDays" class="input" type="number" min="0" max="365" required /></label>
      <label class="field"><span>Max members</span><input v-model.number="form.maxMembers" class="input" type="number" min="1" placeholder="Unlimited" /></label>
      <label class="field"><span>Max branches</span><input v-model.number="form.maxBranches" class="input" type="number" min="1" placeholder="Unlimited" /></label>
      <label class="field"><span>Max staff</span><input v-model.number="form.maxStaff" class="input" type="number" min="1" placeholder="Unlimited" /></label>
      <label class="field"><span>Status</span>
        <select v-model="form.status" class="input"><option value="draft">Draft</option><option value="live">Live</option><option value="retired">Retired</option></select>
      </label>
      <label class="field"><span>Display order</span><input v-model.number="form.sortOrder" class="input" type="number" min="0" max="1000" required /></label>
      <label class="check wide"><input v-model="form.isPublic" type="checkbox" /><span>Show on the website pricing page</span></label>
      <label class="field wide"><span>Features</span><textarea v-model="form.features" class="input" rows="4"></textarea><small>One per line.</small></label>
    </div>
    <p class="muted small">A price change applies to new subscriptions and plan changes. Gyms already on this plan keep their current price.</p>
  </AppDialog>
</template>
