<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import InviteLink from '../components/InviteLink.vue'
import { api } from '../lib/api'
import { CYCLES, cyclePrice, money } from '../lib/format'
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

function submit() {
  return run(async () => {
    created.value = await api('/platform/gyms', {
      body: {
        gym: {
          name: form.name, legalName: blank(form.legalName), gstin: blank(form.gstin), phone: blank(form.phone),
          email: blank(form.email), address: blank(form.address), city: blank(form.city), state: blank(form.state), notes: blank(form.notes),
        },
        owner: { name: form.ownerName, phone: form.ownerPhone, email: blank(form.ownerEmail) },
        planId: form.planId,
        cycle: form.cycle,
        trialDays: form.customTrial ? form.trialDays : undefined,
      },
    })
  })
}
</script>

<template>
  <div v-if="created" class="stack" style="max-width: 640px">
    <h1>{{ created.tenant.name }} is on board</h1>
    <p class="notice success">The gym is active and its trial has started.</p>
    <div v-if="created.inviteToken" class="card stack">
      <h2>Owner invite link</h2>
      <InviteLink :token="created.inviteToken" />
    </div>
    <div class="row">
      <RouterLink class="btn primary" :to="`/gyms/${created.tenant.id}`">Open the gym</RouterLink>
      <RouterLink class="btn" to="/gyms">Back to gyms</RouterLink>
    </div>
  </div>

  <form v-else class="stack" style="max-width: 860px" @submit.prevent="submit">
    <div>
      <RouterLink to="/gyms" class="small">← Gyms</RouterLink>
      <h1>Onboard a gym</h1>
      <p class="muted">Creates the gym, its first branch, the owner's account and a trial subscription in one step.</p>
    </div>

    <section class="card stack">
      <h2>1. Gym</h2>
      <div class="form-grid">
        <label class="field"><span>Gym name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
        <label class="field"><span>City</span><input v-model="form.city" class="input" maxlength="80" /></label>
        <label class="field"><span>State</span><input v-model="form.state" class="input" maxlength="80" /></label>
        <label class="field"><span>Gym phone</span><input v-model="form.phone" class="input" inputmode="tel" placeholder="10-digit mobile" /></label>
        <label class="field"><span>Gym email</span><input v-model="form.email" class="input" type="email" /></label>
        <label class="field"><span>Legal name</span><input v-model="form.legalName" class="input" maxlength="200" /><small>As it should appear on invoices.</small></label>
        <label class="field"><span>GSTIN</span><input v-model="form.gstin" class="input" maxlength="15" style="text-transform: uppercase" /><small>Optional. 15 characters.</small></label>
        <label class="field wide"><span>Address</span><textarea v-model="form.address" class="input" maxlength="500"></textarea></label>
      </div>
    </section>

    <section class="card stack">
      <h2>2. Owner</h2>
      <div class="form-grid">
        <label class="field"><span>Owner name</span><input v-model="form.ownerName" class="input" required maxlength="120" /></label>
        <label class="field"><span>Owner mobile</span><input v-model="form.ownerPhone" class="input" required inputmode="tel" placeholder="10-digit mobile" /><small>The owner signs in with this number.</small></label>
        <label class="field"><span>Owner email</span><input v-model="form.ownerEmail" class="input" type="email" /></label>
      </div>
    </section>

    <section class="card stack">
      <h2>3. Plan</h2>
      <p v-if="plansError" class="notice danger">{{ plansError }}</p>
      <p v-else-if="plans && !plans.length" class="notice warning">There are no live plans. <RouterLink to="/plans">Create or publish a plan</RouterLink> first.</p>
      <div class="form-grid">
        <label class="field">
          <span>Plan</span>
          <select v-model="form.planId" class="input" required>
            <option v-for="p in plans ?? []" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.monthlyPricePaise) }}/month</option>
          </select>
        </label>
        <label class="field">
          <span>Billing cycle</span>
          <select v-model="form.cycle" class="input">
            <option v-for="c in CYCLES" :key="c.value" :value="c.value">
              {{ c.label }}{{ plan?.cycleDiscounts[c.value] ? ` (${plan.cycleDiscounts[c.value]}% off)` : '' }}
            </option>
          </select>
        </label>
        <div class="field">
          <span>Trial</span>
          <label class="check"><input v-model="form.customTrial" type="checkbox" /> <span>Set a different trial length for this gym</span></label>
          <input v-if="form.customTrial" v-model.number="form.trialDays" class="input" type="number" min="0" max="365" aria-label="Trial days" />
        </div>
      </div>
      <div v-if="plan" class="notice">
        {{ trialDays ? `${trialDays}-day free trial, then` : 'No trial:' }}
        <b>{{ money(price) }}</b> + {{ gst }}% GST = <b>{{ money(Math.round(price * (100 + gst) / 100)) }}</b> per {{ form.cycle.replace('_', ' ') }} cycle<span v-if="plan.setupFeePaise">, plus a one-time setup fee of {{ money(plan.setupFeePaise) }} on the first invoice</span>.
      </div>
      <label class="field"><span>Internal notes</span><textarea v-model="form.notes" class="input" maxlength="2000"></textarea><small>Seen only by platform staff.</small></label>
    </section>

    <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
    <div class="row">
      <button class="btn primary" :disabled="busy || !form.planId">{{ busy ? 'Creating…' : 'Onboard gym' }}</button>
      <RouterLink class="btn" to="/gyms">Cancel</RouterLink>
    </div>
  </form>
</template>
