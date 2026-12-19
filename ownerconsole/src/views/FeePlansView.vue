<script setup lang="ts">
import { computed, ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import FeePlanCard from '../figma/fee-plan-card.vue'
import FeePlanForm from '../figma/fee-plan-form.vue'
import Icon from '../figma/Icon.vue'
import { notify } from '../figma/notice'
import { button, primary } from '../figma/tokens'
import { coachingControl, coachingIdle, coachingSelected, errorNotice, skeleton } from '../figma/trainer-ui'
import { api, can } from '../lib/api'
import { useAction, useLoad } from '../lib/useLoad'

const filters = ['All plans', 'Offered', 'Not offered'] as const
type Filter = (typeof filters)[number]
const { data, loading, error, reload } = useLoad(() => api<any[]>('/fee-plans'))
const editable = () => can.manageStaff() && can.writable()
const filter = ref<Filter>('All plans')
const plans = computed(() => data.value ?? [])
const offered = computed(() => plans.value.filter((p) => p.active).length)
const counts = computed(() => [plans.value.length, offered.value, plans.value.length - offered.value])
const visible = computed(() => plans.value.filter((p) => filter.value === 'All plans' || p.active === (filter.value === 'Offered')))
const known = computed(() => plans.value.every((p) => p.members !== undefined))
const modal = ref<{ plan?: any } | null>(null)
const removing = ref(false)
const { busy, error: formError, run } = useAction()
function open(plan?: any) { formError.value = ''; modal.value = { plan } }

async function save(form: { name: string; months: number; fee: number; offered: boolean }) {
  const existing = modal.value?.plan
  if (!form.name || !Number.isInteger(form.months) || form.months < 1 || !Number.isFinite(form.fee) || form.fee < 0) return
  const body = { name: form.name, months: form.months, pricePaise: Math.round(form.fee * 100), active: form.offered }
  if (await run(() => (existing ? api(`/fee-plans/${existing.id}`, { method: 'PATCH', body }) : api('/fee-plans', { body })))) {
    if (!existing || existing.active !== form.offered) filter.value = 'All plans'
    notify(`${form.name} was ${existing ? 'updated' : 'added'}.`)
    modal.value = null
    await reload()
  }
}
async function remove() {
  const plan = modal.value?.plan
  removing.value = true
  const ok = await run(() => api(`/fee-plans/${plan.id}`, { method: 'DELETE' }))
  removing.value = false
  if (ok) { notify(`${plan.name} was deleted.`); modal.value = null; await reload() }
}
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 340 160" class="pointer-events-none absolute -right-6 -bottom-16 -z-10 w-[360px] text-gold/20" fill="none" stroke="currentColor">
        <circle v-for="r in [32, 50, 68, 86, 104]" :key="r" cx="218" cy="91" :r="r" />
        <path d="M204 77h27m-27 9h27m-25-9c18 0 20 18 0 18l19 17" stroke-width="1.5" />
      </svg>
      <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="wallet" :size="17" />Membership pricing</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Fee plans</h1><p class="mt-2 text-sm leading-6 text-muted">Set what members pay, how long plans last, and which plans are offered.</p></div>
      <button v-if="editable()" type="button" :class="primary" @click="open()"><Icon name="plus" />Add plan</button>
    </header>

    <p v-if="error" role="alert" :class="errorNotice">{{ error }}</p>
    <div v-else-if="loading && !data" class="grid items-start gap-4 @5xl:grid-cols-[minmax(0,1fr)_17rem]"><div class="space-y-3"><div :class="`${skeleton} h-16`" /><div :class="`${skeleton} h-44`" /></div><div :class="`${skeleton} h-56`" /></div>
    <div v-else-if="data" class="grid items-start gap-4 @5xl:grid-cols-[minmax(0,1fr)_17rem]">
      <section class="min-w-0 space-y-3" aria-labelledby="plan-catalog">
        <header class="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-edge bg-[#19191b] px-4 py-3 sm:px-5">
          <h2 id="plan-catalog" class="text-lg font-bold tracking-tight">Plan catalog</h2>
          <div class="flex flex-wrap gap-1" role="group" aria-label="Filter plans by availability"><button v-for="(option, i) in filters" :key="option" type="button" :aria-pressed="filter === option" :class="`${coachingControl} ${filter === option ? coachingSelected : coachingIdle}`" @click="filter = option">{{ option }} <span class="ml-1 text-xs tabular-nums">{{ counts[i] }}</span></button></div>
        </header>
        <p class="sr-only" role="status">{{ visible.length }} {{ visible.length === 1 ? 'plan' : 'plans' }} shown</p>
        <ul v-if="visible.length" class="grid gap-3"><li v-for="plan in visible" :key="plan.id" class="min-w-0"><FeePlanCard :plan="plan" :editable="editable()" @edit="open(plan)" /></li></ul>
        <div v-else class="rounded-2xl border border-edge bg-[#19191b] p-8 text-center"><p class="font-bold">{{ plans.length ? `No ${filter.toLowerCase()} to show` : 'No fee plans yet' }}</p><p v-if="!plans.length" class="mt-1 text-sm text-muted">Add the plans you sell, like a one-month, three-month or yearly membership.</p><button v-if="plans.length" type="button" :class="`${button} mt-3`" @click="filter = 'All plans'">View all plans</button><button v-else-if="editable()" type="button" :class="`${button} mt-3`" @click="open()">Add plan</button></div>
      </section>
      <aside class="rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5" aria-labelledby="plan-visibility">
        <span class="mb-3 grid size-10 place-items-center rounded-lg border border-[#534522] bg-[#302819] text-gold"><Icon name="users" /></span>
        <h2 id="plan-visibility" class="font-bold tracking-tight">Member app visibility</h2>
        <p class="mt-1 text-sm leading-6 text-muted">Only offered plans can be given to new members.</p>
        <dl class="mt-3 divide-y divide-edge border-t border-edge">
          <div class="flex min-h-11 items-center justify-between gap-3 py-2 text-sm"><dt class="text-muted">Offered plans</dt><dd class="font-bold text-ink tabular-nums">{{ offered }}</dd></div>
          <div class="flex min-h-11 items-center justify-between gap-3 py-2 text-sm"><dt class="text-muted">Members on plans</dt><dd class="font-bold text-ink tabular-nums">{{ known ? plans.reduce((t, p) => t + p.members, 0) : '—' }}</dd></div>
        </dl>
        <p class="mt-2 rounded-lg border border-edge bg-canvas p-3 text-sm leading-5 text-muted">Changes are saved to your gym right away.</p>
      </aside>
    </div>

    <Dialog v-if="modal" :title="modal.plan ? 'Edit fee plan' : 'Add fee plan'" @close="modal = null">
      <FeePlanForm :plan="modal.plan" :busy="busy" :error="formError" @save="save" />
      <button v-if="modal.plan" type="button" :disabled="busy" :class="`${button} mt-3`" @click="remove">{{ removing ? 'Deleting…' : 'Delete plan' }}</button>
      <p v-if="modal.plan" class="mt-2 text-sm text-muted">A plan that members still use cannot be deleted. Mark it Not offered instead.</p>
    </Dialog>
  </div>
</template>
