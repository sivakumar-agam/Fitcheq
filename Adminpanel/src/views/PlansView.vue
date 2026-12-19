<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can } from '../lib/api'
import { money } from '../lib/format'
import { toast } from '../lib/toast'
import { buttonSm, check, errorNotice, hint, input, labelCls, primary, textarea } from '../lib/ui'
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
    toast('Plan saved')
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Plans" eyebrow="Billing" icon="layers" description="What gyms can subscribe to. Only live plans can be chosen; public ones also show on the website.">
    <template v-if="can.managePlatform()" #actions><button :class="primary" type="button" @click="open()"><Icon name="plus" :size="16" />New plan</button></template>
  </PageHeader>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="3" />
  <Panel v-else-if="plans && !plans.length" title="Plans">
    <EmptyState icon="layers" title="No plans yet" text="Create a plan with a monthly price and a trial length. Gyms cannot be onboarded until one plan is live.">
      <button v-if="can.managePlatform()" :class="primary" type="button" @click="open()"><Icon name="plus" :size="16" />New plan</button>
    </EmptyState>
  </Panel>
  <div v-else class="grid gap-4 [grid-template-columns:repeat(auto-fit,minmax(min(290px,100%),1fr))]">
    <article v-for="plan in plans" :key="plan.id" class="flex min-w-0 flex-col gap-4 rounded-2xl border border-edge bg-linear-to-b from-[#222225] to-[#1c1c1f] p-5 shadow-business-card">
      <div class="flex items-start justify-between gap-3">
        <div class="min-w-0"><h2 class="text-lg font-bold tracking-tight">{{ plan.name }}</h2><span class="text-xs text-muted">{{ plan.code }}{{ plan.isPublic ? '' : ' · hidden from website' }}</span></div>
        <StatusBadge :status="plan.status" />
      </div>
      <div><span class="text-3xl font-extrabold tracking-tight text-gold tabular-nums">{{ money(plan.monthlyPricePaise) }}</span> <span class="text-sm text-muted">/ month + GST</span></div>
      <p v-if="plan.description" class="text-sm leading-6 text-muted">{{ plan.description }}</p>
      <div class="grid grid-cols-2 gap-2 sm:grid-cols-4">
        <div v-for="[k, v] in [['Trial', `${plan.trialDays} days`], ['Members', plan.maxMembers ?? '∞'], ['Branches', plan.maxBranches ?? '∞'], ['Staff', plan.maxStaff ?? '∞']]" :key="k" class="rounded-lg border border-edge bg-canvas px-3 py-2"><div class="text-xs text-muted">{{ k }}</div><div class="font-bold tabular-nums">{{ v }}</div></div>
      </div>
      <dl class="divide-y divide-edge border-y border-edge text-sm">
        <div class="flex min-h-11 items-center justify-between gap-3 py-2"><dt class="text-muted">Discounts</dt><dd class="text-right">{{ plan.cycleDiscounts.quarterly ?? 0 }}% / {{ plan.cycleDiscounts.half_yearly ?? 0 }}% / {{ plan.cycleDiscounts.annual ?? 0 }}% <span class="text-xs text-muted">(3, 6, 12 months)</span></dd></div>
        <div class="flex min-h-11 items-center justify-between gap-3 py-2"><dt class="text-muted">Setup fee</dt><dd>{{ plan.setupFeePaise ? money(plan.setupFeePaise) : 'None' }}</dd></div>
      </dl>
      <ul v-if="plan.features.length" class="m-0 flex list-none flex-col gap-1.5 p-0 text-sm text-muted"><li v-for="f in plan.features" :key="f" class="flex items-start gap-2"><span class="mt-0.5 text-[#86e0a8]"><Icon name="check" :size="14" /></span>{{ f }}</li></ul>
      <div class="mt-auto flex items-center justify-between gap-3">
        <span class="inline-flex items-center gap-1.5 text-xs text-muted"><Icon name="building" :size="13" />{{ plan.gymCount }} gym{{ plan.gymCount === 1 ? '' : 's' }} on this plan</span>
        <button v-if="can.managePlatform()" :class="buttonSm" type="button" @click="open(plan)"><Icon name="edit" :size="14" />Edit</button>
      </div>
    </article>
  </div>

  <AppDialog v-if="editing" open wide :title="editing === 'new' ? 'New plan' : 'Edit plan'" confirm-label="Save plan" :busy="busy" :error="saveError" @close="editing = null" @confirm="save">
    <div class="grid gap-4 sm:grid-cols-2">
      <label class="block"><span :class="labelCls">Name</span><input v-model="form.name" :class="`${input} mt-1.5`" required maxlength="80" /></label>
      <label class="block"><span :class="labelCls">Code</span><input v-model="form.code" :class="`${input} mt-1.5`" required :disabled="editing !== 'new'" pattern="[a-z][a-z0-9_-]+" /><small :class="hint">Lowercase, cannot be changed later.</small></label>
      <label class="block sm:col-span-2"><span :class="labelCls">Description</span><input v-model="form.description" :class="`${input} mt-1.5`" maxlength="500" /></label>
      <div class="border-b border-edge pt-2 pb-1 text-xs font-bold tracking-[.1em] text-gold uppercase sm:col-span-2">Pricing</div>
      <label class="block"><span :class="labelCls">Monthly price (₹)</span><input v-model.number="form.priceRupees" :class="`${input} mt-1.5`" type="number" min="0" step="1" required /></label>
      <label class="block"><span :class="labelCls">Setup fee (₹)</span><input v-model.number="form.setupRupees" :class="`${input} mt-1.5`" type="number" min="0" step="1" required /></label>
      <label class="block"><span :class="labelCls">Quarterly discount %</span><input v-model.number="form.quarterly" :class="`${input} mt-1.5`" type="number" min="0" max="90" required /></label>
      <label class="block"><span :class="labelCls">Half-yearly discount %</span><input v-model.number="form.halfYearly" :class="`${input} mt-1.5`" type="number" min="0" max="90" required /></label>
      <label class="block"><span :class="labelCls">Annual discount %</span><input v-model.number="form.annual" :class="`${input} mt-1.5`" type="number" min="0" max="90" required /></label>
      <label class="block"><span :class="labelCls">Trial days</span><input v-model.number="form.trialDays" :class="`${input} mt-1.5`" type="number" min="0" max="365" required /></label>
      <div class="border-b border-edge pt-2 pb-1 text-xs font-bold tracking-[.1em] text-gold uppercase sm:col-span-2">Limits</div>
      <label class="block"><span :class="labelCls">Max members</span><input v-model.number="form.maxMembers" :class="`${input} mt-1.5`" type="number" min="1" placeholder="Unlimited" /></label>
      <label class="block"><span :class="labelCls">Max branches</span><input v-model.number="form.maxBranches" :class="`${input} mt-1.5`" type="number" min="1" placeholder="Unlimited" /></label>
      <label class="block"><span :class="labelCls">Max staff</span><input v-model.number="form.maxStaff" :class="`${input} mt-1.5`" type="number" min="1" placeholder="Unlimited" /></label>
      <div class="border-b border-edge pt-2 pb-1 text-xs font-bold tracking-[.1em] text-gold uppercase sm:col-span-2">Visibility</div>
      <label class="block"><span :class="labelCls">Status</span>
        <select v-model="form.status" :class="`${input} mt-1.5`"><option value="draft">Draft</option><option value="live">Live</option><option value="retired">Retired</option></select>
      </label>
      <label class="block"><span :class="labelCls">Display order</span><input v-model.number="form.sortOrder" :class="`${input} mt-1.5`" type="number" min="0" max="1000" required /></label>
      <label :class="`${check} sm:col-span-2`"><input v-model="form.isPublic" type="checkbox" class="mt-1 shrink-0" /><span>Show on the website pricing page</span></label>
      <label class="block sm:col-span-2"><span :class="labelCls">Features</span><textarea v-model="form.features" :class="`${textarea} mt-1.5`" rows="4" placeholder="Diet and workout plans&#10;Member and trainer apps&#10;Fee tracking"></textarea><small :class="hint">One per line.</small></label>
    </div>
    <p class="text-xs text-muted">A price change applies to new subscriptions and plan changes. Gyms already on this plan keep their current price.</p>
  </AppDialog>
</template>

