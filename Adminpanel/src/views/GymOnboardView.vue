<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import Icon from '../components/Icon.vue'
import InviteLink from '../components/InviteLink.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import { api } from '../lib/api'
import { CYCLES, cyclePrice, money } from '../lib/format'
import { toast } from '../lib/toast'
import { button, check, errorNotice, hint, infoNotice, input, labelCls, okNotice, primary, textarea, warnNotice } from '../lib/ui'
import { useAction, useLoad } from '../lib/useLoad'

const { data: plans, error: plansError } = useLoad(async () => {
  const all = await api<any[]>('/platform/plans')
  const live = all.filter((p) => p.status === 'live')
  if (live.length && !form.planId) form.planId = live[0].id
  return live
})
const { data: settings } = useLoad(() => api('/platform/settings'))

const form = reactive({
  name: '', legalName: '', gstin: '', phone: '', email: '', address: '', city: '', state: '', notes: '',
  ownerName: '', ownerPhone: '', ownerEmail: '',
  planId: '', cycle: 'monthly', customTrial: false, trialDays: 14,
})
const plan = computed(() => plans.value?.find((p) => p.id === form.planId))
const price = computed(() => (plan.value ? cyclePrice(plan.value, form.cycle) : 0))
const gst = computed(() => settings.value?.billing.gstPercent ?? 0)
const trialDays = computed(() => (form.customTrial ? form.trialDays : (plan.value?.trialDays ?? 0)))

const { busy, error, run } = useAction()
const created = ref<{ tenant: any; inviteToken: string | null } | null>(null)
const blank = (v: string) => v.trim() || undefined

async function submit() {
  if (await run(createGym)) toast('Gym onboarded 🎉')
}
async function createGym() {
  created.value = await api('/platform/gyms', {
    body: {
      gym: {
        name: form.name, legalName: blank(form.legalName), gstin: blank(form.gstin), phone: blank(form.phone),
        email: blank(form.email), address: blank(form.address), city: blank(form.city), state: blank(form.state), notes: blank(form.notes),
      },
      owner: { name: form.ownerName, phone: form.ownerPhone, email: form.ownerEmail.trim() },
      planId: form.planId,
      cycle: form.cycle,
      trialDays: form.customTrial ? form.trialDays : undefined,
    },
  })
}
</script>

<template>
  <div v-if="created" class="max-w-[640px] space-y-4">
    <PageHeader :title="`${created.tenant.name} is on board`" icon="check" />
    <p :class="`${okNotice} flex items-center gap-2`"><Icon name="check" :size="16" /><span>The gym is active and its trial has started.</span></p>
    <Panel v-if="created.inviteToken" title="Owner invite link"><div class="p-4 sm:p-5"><InviteLink :token="created.inviteToken" /></div></Panel>
    <div class="flex flex-wrap gap-2">
      <RouterLink :class="primary" :to="`/gyms/${created.tenant.id}`">Open the gym<Icon name="chevron-right" :size="16" /></RouterLink>
      <RouterLink :class="button" to="/gyms">Back to gyms</RouterLink>
    </div>
  </div>

  <form v-else class="max-w-[860px] space-y-4" @submit.prevent="submit">
    <PageHeader title="Onboard a gym" icon="building" :back="{ to: '/gyms', label: 'Gyms' }" description="Creates the gym, its first branch, the owner's account and a trial subscription in one step." />

    <Panel title="1. Gym"><section class="space-y-4 p-4 sm:p-5">
      <div class="grid gap-4 sm:grid-cols-2">
        <label class="block"><span :class="labelCls">Gym name</span><input v-model="form.name" :class="`${input} mt-1.5`" required maxlength="120" autofocus /></label>
        <label class="block"><span :class="labelCls">City</span><input v-model="form.city" :class="`${input} mt-1.5`" maxlength="80" /></label>
        <label class="block"><span :class="labelCls">State</span><input v-model="form.state" :class="`${input} mt-1.5`" maxlength="80" /></label>
        <label class="block"><span :class="labelCls">Gym phone</span><input v-model="form.phone" :class="`${input} mt-1.5`" inputmode="tel" placeholder="10-digit mobile" /></label>
        <label class="block"><span :class="labelCls">Gym email</span><input v-model="form.email" :class="`${input} mt-1.5`" type="email" /></label>
        <label class="block"><span :class="labelCls">Legal name</span><input v-model="form.legalName" :class="`${input} mt-1.5`" maxlength="200" /><small :class="hint">As it should appear on invoices.</small></label>
        <label class="block"><span :class="labelCls">GSTIN</span><input v-model="form.gstin" :class="`${input} mt-1.5`" maxlength="15" class="uppercase" /><small :class="hint">Optional. 15 characters.</small></label>
        <label class="block sm:col-span-2"><span :class="labelCls">Address</span><textarea v-model="form.address" :class="`${textarea} mt-1.5`" maxlength="500"></textarea></label>
      </div>
    </section></Panel>

    <Panel title="2. Owner"><section class="space-y-4 p-4 sm:p-5">
      <div class="grid gap-4 sm:grid-cols-2">
        <label class="block"><span :class="labelCls">Owner name</span><input v-model="form.ownerName" :class="`${input} mt-1.5`" required maxlength="120" /></label>
        <label class="block"><span :class="labelCls">Owner mobile</span><input v-model="form.ownerPhone" :class="`${input} mt-1.5`" required inputmode="tel" placeholder="10-digit mobile" /><small :class="hint">The owner signs in with this number.</small></label>
        <label class="block"><span :class="labelCls">Owner email (used to sign in)</span><input v-model="form.ownerEmail" :class="`${input} mt-1.5`" type="email" required /></label>
      </div>
    </section></Panel>

    <Panel title="3. Plan"><section class="space-y-4 p-4 sm:p-5">
      <p v-if="plansError" :class="errorNotice" role="alert">{{ plansError }}</p>
      <p v-else-if="plans && !plans.length" :class="warnNotice">There are no live plans. <RouterLink to="/plans">Create or publish a plan</RouterLink> first.</p>
      <div class="grid gap-4 sm:grid-cols-2">
        <label class="block"><span :class="labelCls">Plan</span>
          <select v-model="form.planId" :class="`${input} mt-1.5`" required>
            <option v-for="p in plans ?? []" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.monthlyPricePaise) }}/month</option>
          </select>
        </label>
        <label class="block"><span :class="labelCls">Billing cycle</span>
          <select v-model="form.cycle" :class="`${input} mt-1.5`">
            <option v-for="c in CYCLES" :key="c.value" :value="c.value">
              {{ c.label }}{{ plan?.cycleDiscounts[c.value] ? ` (${plan.cycleDiscounts[c.value]}% off)` : '' }}
            </option>
          </select>
        </label>
        <div class="block">
          <span :class="labelCls">Trial</span>
          <label :class="check"><input v-model="form.customTrial" type="checkbox" class="mt-1 shrink-0" /> <span>Set a different trial length for this gym</span></label>
          <input v-if="form.customTrial" v-model.number="form.trialDays" :class="`${input} mt-1.5`" type="number" min="0" max="365" aria-label="Trial days" />
        </div>
      </div>
      <div v-if="plan" :class="infoNotice">
        <Icon name="rupee" :size="16" />
        <span>
          {{ trialDays ? `${trialDays}-day free trial, then` : 'No trial:' }}
          <b>{{ money(price) }}</b> + {{ gst }}% GST = <b>{{ money(Math.round(price * (100 + gst) / 100)) }}</b> per {{ form.cycle.replace('_', ' ') }} cycle<span v-if="plan.setupFeePaise">, plus a one-time setup fee of {{ money(plan.setupFeePaise) }} on the first invoice</span>.
        </span>
      </div>
      <label class="block"><span :class="labelCls">Internal notes</span><textarea v-model="form.notes" :class="`${textarea} mt-1.5`" maxlength="2000"></textarea><small :class="hint">Seen only by platform staff.</small></label>
    </section></Panel>

    <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
    <div class="flex flex-wrap gap-2">
      <button :class="primary" :disabled="busy || !form.planId"><Icon name="check" :size="16" />{{ busy ? 'Creating…' : 'Onboard gym' }}</button>
      <RouterLink :class="button" to="/gyms">Cancel</RouterLink>
    </div>
  </form>
</template>
