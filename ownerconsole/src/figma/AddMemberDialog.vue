<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { api, can } from '../lib/api'
import { money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'
import MIcon from './MIcon.vue'
import MemberInviteLink from './member-invite-link.vue'
import { avatar } from './member-util'
import { rupees } from './tokens'

/** The prototype's "Add new member" dialog (AddMemberDialog + OnboardingDialog), saving through the real API. */
const emit = defineEmits<{ close: []; saved: [] }>()
const input = 'mt-1.5 block min-h-11 w-full min-w-0 rounded-lg border border-[#49494f] bg-[#111113] px-3 text-sm text-ink placeholder:text-muted hover:border-[#74747e]'
const secondary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-lg border border-[#49494f] bg-[#202023] px-3.5 text-sm font-semibold text-ink hover:bg-[#2b2b30]'
const el = ref<HTMLDialogElement>()
const nameInput = ref<HTMLInputElement>()
const { data: trainers } = useLoad(async () => (can.viewStaff() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
const { data: plans } = useLoad(async () => (can.viewFees() ? (await api<any[]>('/fee-plans')).filter((p) => p.active) : []))

const form = reactive({ name: '', phone: '', email: '', gender: '', trainerId: '', dietType: '', goal: '', heightCm: '', weightKg: '', targetWeightKg: '', feePlanId: '', firstPayment: '' })
const { busy, error, run } = useAction()
const created = ref<{ member: any; inviteToken: string | null; paymentNote?: string } | null>(null)
const plan = computed(() => plans.value?.find((p: any) => p.id === form.feePlanId))
const num = (v: string) => (v === '' ? undefined : Number(v))
const trimmed = (v: string) => v.trim() || undefined

onMounted(() => { el.value?.showModal(); nameInput.value?.focus({ preventScroll: true }) })
function dismiss() { el.value?.close(); emit('close') }

async function submit() {
  let paymentNote = ''
  const ok = await run(async () => {
    const result = await api('/members', { body: {
      name: form.name.trim(), phone: form.phone.trim(), email: trimmed(form.email), gender: form.gender || undefined,
      heightCm: num(form.heightCm), weightKg: num(form.weightKg), targetWeightKg: num(form.targetWeightKg),
      dietType: form.dietType || 'veg', goal: trimmed(form.goal), trainerId: form.trainerId || undefined, feePlanId: form.feePlanId || undefined,
    } })
    created.value = { ...result }
    if (form.firstPayment && plan.value && can.manageFees()) {
      try {
        await api(`/members/${result.member.id}/payments`, { body: { amountPaise: plan.value.pricePaise, method: form.firstPayment, months: plan.value.months } })
        paymentNote = `First payment of ${money(plan.value.pricePaise)} recorded.`
      } catch {
        paymentNote = 'The member was added, but the first payment could not be recorded. Record it from their membership tab.'
      }
      created.value = { ...result, paymentNote }
    }
  })
  if (ok) emit('saved')
}
function another() {
  Object.assign(form, { name: '', phone: '', email: '', gender: '', trainerId: '', dietType: '', goal: '', heightCm: '', weightKg: '', targetWeightKg: '', feePlanId: '', firstPayment: '' })
  created.value = null
  error.value = ''
}
</script>

<template>
  <dialog ref="el" aria-labelledby="add-member-title" class="m-auto max-h-[calc(100dvh-1rem)] w-[calc(100%-1rem)] max-w-[970px] overflow-hidden rounded-2xl border border-[#414147] bg-[#161618] p-0 text-ink shadow-[0_28px_100px_#000b] backdrop:bg-[#060607]/75 backdrop:backdrop-blur-[3px] sm:max-h-[calc(100dvh-3rem)] sm:w-[calc(100%-3rem)]" @cancel.prevent="dismiss">
    <form class="flex max-h-[calc(100dvh-1rem-2px)] min-w-0 flex-col sm:max-h-[calc(100dvh-3rem-2px)]" @submit.prevent="submit">
      <header class="flex shrink-0 items-start gap-3 border-b border-edge bg-linear-to-r from-[#292419] via-[#201f20] to-[#1b1b1e] p-4 sm:items-center sm:gap-4 sm:px-6 sm:py-5">
        <span class="grid size-11 shrink-0 place-items-center rounded-xl border border-[#67542c] bg-[#3a301c] text-gold sm:size-13"><MIcon name="person" :size="22" /></span>
        <div class="min-w-0 flex-1">
          <p class="text-sm font-semibold text-gold">Member onboarding</p>
          <h2 id="add-member-title" class="text-2xl leading-tight font-extrabold tracking-tight sm:text-3xl">{{ created ? `${created.member.name} added` : 'Add new member' }}</h2>
          <p class="mt-1 text-sm text-muted">{{ created ? `Member number ${created.member.memberNo} created.` : 'Set up their profile, fitness goals and membership.' }}</p>
        </div>
        <button type="button" aria-label="Close add member form" :class="`${secondary} size-11 shrink-0 px-0 text-muted`" @click="dismiss"><MIcon name="close" /></button>
      </header>

      <div v-if="created" class="min-h-0 space-y-4 overflow-y-auto overscroll-contain p-4 sm:p-6">
        <p class="flex items-center gap-2 rounded-xl border border-gold/30 bg-gold/10 px-3 py-2.5 text-sm text-gold"><MIcon name="check" :size="16" />{{ created.member.name }} is now a member (number {{ created.member.memberNo }}).</p>
        <p v-if="created.paymentNote" class="text-sm text-muted">{{ created.paymentNote }}</p>
        <template v-if="created.inviteToken">
          <p class="text-sm">Send this link so they can set a password and sign in to the member app.</p>
          <MemberInviteLink :token="created.inviteToken" />
        </template>
      </div>
      <div v-else class="min-h-0 overflow-y-auto overscroll-contain">
        <div class="grid items-start gap-4 p-4 sm:p-6 md:grid-cols-[minmax(0,1fr)_13rem] lg:grid-cols-[minmax(0,1fr)_15rem]">
          <div class="min-w-0 space-y-4">
            <fieldset class="relative min-w-0 rounded-xl border border-edge bg-[#1b1b1e] px-4 pt-2 pb-4">
              <legend class="ml-0.5 px-2 text-base font-bold"><span class="mr-2 font-mono text-sm font-semibold text-gold">01</span>Member details</legend>
              <p class="mb-3 text-sm leading-5 text-muted">Name and mobile number are required.</p>
              <div class="grid gap-x-3 gap-y-3.5 sm:grid-cols-2">
                <label class="block min-w-0 text-sm font-medium text-ink">Full name (required)<input ref="nameInput" v-model="form.name" name="name" required pattern=".*\S.*" maxlength="100" placeholder="e.g. Arjun Mehta" :class="input" /></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Mobile number (required)<input v-model="form.phone" name="phone" required type="tel" inputmode="numeric" pattern="[0-9]{10}" maxlength="10" title="Enter a 10-digit mobile number" placeholder="10 digits" :class="input" /></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Email<input v-model="form.email" name="email" type="email" maxlength="200" placeholder="Optional" :class="input" /></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Gender<select v-model="form.gender" name="gender" :class="input"><option value="">Not set</option><option value="male">Male</option><option value="female">Female</option><option value="other">Other</option></select></label>
              </div>
            </fieldset>
            <fieldset class="relative min-w-0 rounded-xl border border-edge bg-[#1b1b1e] px-4 pt-2 pb-4">
              <legend class="ml-0.5 px-2 text-base font-bold"><span class="mr-2 font-mono text-sm font-semibold text-gold">02</span>Fitness profile</legend>
              <p class="mb-3 text-sm leading-5 text-muted">Assign a trainer or record a starting point.</p>
              <div class="grid gap-x-3 gap-y-3.5 sm:grid-cols-2">
                <label class="block min-w-0 text-sm font-medium text-ink">Trainer<select v-model="form.trainerId" name="trainer" :class="input"><option value="">Not assigned</option><option v-for="t in trainers" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Diet preference<select v-model="form.dietType" name="diet" :class="input"><option value="">Not set</option><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Primary goal<select v-model="form.goal" name="goal" :class="input"><option value="">Not set</option><option v-for="g in ['Lose weight', 'Build muscle', 'Improve fitness', 'Maintain weight']" :key="g">{{ g }}</option></select></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Height (cm)<input v-model="form.heightCm" name="height" type="number" min="50" max="260" step="1" placeholder="e.g. 175" :class="input" /></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Starting weight (kg)<input v-model="form.weightKg" name="start" type="number" min="20" max="400" step=".1" placeholder="e.g. 80" :class="input" /></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Target weight (kg)<input v-model="form.targetWeightKg" name="target" type="number" min="20" max="250" step=".1" placeholder="e.g. 75" :class="input" /></label>
              </div>
            </fieldset>
            <fieldset v-if="can.viewFees()" class="relative min-w-0 rounded-xl border border-edge bg-[#1b1b1e] px-4 pt-2 pb-4">
              <legend class="ml-0.5 px-2 text-base font-bold"><span class="mr-2 font-mono text-sm font-semibold text-gold">03</span>Membership</legend>
              <p class="mb-3 text-sm leading-5 text-muted">Choose a plan{{ can.manageFees() ? ' and record the first payment if it is already collected' : '' }}.</p>
              <div class="grid gap-x-3 gap-y-3.5 sm:grid-cols-2">
                <label class="block min-w-0 text-sm font-medium text-ink">Fee plan<select v-model="form.feePlanId" name="plan" :class="input" @change="form.firstPayment = ''"><option value="">No plan yet</option><option v-for="p in plans" :key="p.id" :value="p.id">{{ p.name }}</option></select></label>
                <label class="block min-w-0 text-sm font-medium text-ink">Fee (₹)<input :value="plan ? rupees(plan.pricePaise) : ''" name="fee" readonly tabindex="-1" placeholder="Set by the plan" :class="`${input} text-muted`" /></label>
                <label v-if="plan && can.manageFees()" class="block min-w-0 text-sm font-medium text-ink sm:col-span-2">First payment<select v-model="form.firstPayment" name="through" :class="input"><option value="">Not collected yet</option><option value="cash">Collected in cash</option><option value="upi">Collected by UPI</option><option value="card">Collected by card</option></select>
                  <span class="mt-1 block text-sm font-normal text-muted">{{ form.firstPayment ? `Records ${money(plan.pricePaise)} for ${plan.months} month${plan.months === 1 ? '' : 's'} and sets the paid-through date.` : 'Leave empty to add the payment later.' }}</span></label>
              </div>
            </fieldset>
          </div>
          <aside class="min-w-0 space-y-3 md:sticky md:top-0" aria-label="Member preview">
            <div class="rounded-xl border border-[#51442d] bg-linear-to-br from-[#2d2619] to-[#1e1c1a] p-4">
              <p class="text-sm font-semibold text-gold">Profile preview</p>
              <span aria-hidden="true" class="mt-4 grid size-12 place-items-center rounded-xl border border-[#67542c] bg-[#3a301c] text-base font-bold text-gold">{{ form.name.trim() ? avatar(form.name) : '' }}<MIcon v-if="!form.name.trim()" name="person" :size="21" /></span>
              <p class="mt-3 font-bold wrap-break-word">{{ form.name.trim() || 'New member' }}</p>
              <p class="mt-1 text-sm wrap-break-word text-muted">Member</p>
            </div>
            <div class="rounded-xl border border-edge bg-[#1b1b1e] p-4">
              <h3 class="text-sm font-bold">Sign-in</h3>
              <p class="mt-1 text-sm leading-5 text-muted">After saving you get a one-time link. The member opens it, sets their own password and signs in with their mobile number.</p>
            </div>
          </aside>
        </div>
      </div>

      <footer class="flex shrink-0 flex-wrap items-center justify-between gap-x-4 gap-y-2 border-t border-edge bg-[#1b1b1e] px-4 py-3 sm:px-6">
        <p v-if="error" role="alert" class="flex items-center gap-2 text-sm text-gold"><MIcon name="alert" :size="16" />{{ error }}</p>
        <p v-else class="flex items-center gap-2 text-sm text-muted"><span class="text-gold"><MIcon name="info" :size="16" /></span>{{ created ? 'Saved' : 'A sign-in link is created for the member' }}</p>
        <div class="ml-auto flex flex-wrap justify-end gap-2">
          <template v-if="created"><button type="button" :class="secondary" @click="another">Add another</button><button type="button" class="inline-flex min-h-11 items-center justify-center gap-2 rounded-lg bg-gold px-4 text-sm font-bold text-[#151105] hover:bg-[#f3d67a]" @click="dismiss">Done</button></template>
          <template v-else>
            <button type="button" :class="secondary" @click="dismiss">Cancel</button>
            <button type="submit" :disabled="busy" class="inline-flex min-h-11 items-center justify-center gap-2 rounded-lg bg-gold px-4 text-sm font-bold text-[#151105] hover:bg-[#f3d67a] disabled:opacity-60">{{ busy ? 'Adding…' : 'Add member' }}<MIcon name="arrow" :size="16" /></button>
          </template>
        </div>
      </footer>
    </form>
  </dialog>
</template>
