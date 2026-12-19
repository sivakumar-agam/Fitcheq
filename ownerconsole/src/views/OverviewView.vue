<script setup lang="ts">
import { computed, defineAsyncComponent, ref } from 'vue'
import { useRouter } from 'vue-router'
import FeesChart from '../figma/business-FeesChart.vue'
import Icon from '../figma/Icon.vue'
import Panel from '../figma/Panel.vue'
import Section from '../figma/Section.vue'
import type { IconName } from '../figma/paths'
import { bordered, button, money, primary, rupees } from '../figma/tokens'
import RemindDialog from '../components/RemindDialog.vue'
import { api, can, session } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const router = useRouter()
const owner = can.manageStaff()
const { data, loading, error, reload } = useLoad(() => (owner ? api('/reports/business') : Promise.resolve(null)))

// Agent B owns the Add member dialog. Resolved at build time, so a missing file never breaks the build.
const dialogs = import.meta.glob('../figma/AddMemberDialog.vue')
const AddMemberDialog = dialogs['../figma/AddMemberDialog.vue'] ? defineAsyncComponent(dialogs['../figma/AddMemberDialog.vue'] as () => Promise<any>) : null
const adding = ref(false)
function addMember() {
  if (AddMemberDialog) adding.value = true
  else void router.push('/members?add=1')
}
function added() {
  adding.value = false
  void reload()
}

const today = new Date()
const todayText = today.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' })
const todayIso = new Date(today.getTime() - today.getTimezoneOffset() * 60000).toISOString().slice(0, 10)

/** Six months, oldest first, with each month's change on the month before (rupees). */
const months = computed(() =>
  ((data.value?.collections.months ?? []) as any[]).map((m) => ({
    key: m.month, month: m.label, year: m.year, value: rupees(m.totalPaise),
    previous: m.previousMonthPaise == null ? null : rupees(m.previousMonthPaise), percent: m.changePercent as number | null,
  })),
)
const owing = computed<any[]>(() => data.value?.paymentsToCollect.items ?? [])

const summary = computed(() => {
  const k = data.value.kpis
  const f = k.feesCollected
  const detail = f.changePercent == null ? (f.previousMonthPaise ? `${money(rupees(f.totalPaise))} vs ${money(rupees(f.previousMonthPaise))}` : f.totalPaise ? 'new' : 'No fees recorded yet') : `${f.changePercent >= 0 ? '+' : ''}${f.changePercent}% vs last month`
  const cards: { label: string; value: string | number; detail: string; icon: IconName; tone: string; tile: string; featured?: boolean; trend?: boolean }[] = [
    { label: `Fees collected, ${f.label}`, value: money(rupees(f.totalPaise)), detail, icon: 'wallet', tone: 'text-gold', tile: 'border-[#695421] bg-[#3b3018] text-gold', featured: true, trend: true },
    { label: 'Overdue', value: money(rupees(k.overdue.totalPaise)), detail: `${k.overdue.members} ${k.overdue.members === 1 ? 'member' : 'members'}`, icon: 'alert', tone: 'text-[#ff8277]', tile: 'border-[#683b35] bg-[#392523] text-[#ff8277]' },
    { label: 'Renewals, next 7 days', value: money(rupees(k.renewals.totalPaise)), detail: `${k.renewals.members} ${k.renewals.members === 1 ? 'member' : 'members'}`, icon: 'renew', tone: 'text-ink', tile: 'border-[#675127] bg-[#372c1e] text-[#f6bd65]' },
    { label: 'Active members', value: k.activeMembers.total, detail: `${k.activeMembers.newThisMonth} new this month · ${k.activeMembers.atRisk} at risk`, icon: 'users', tone: 'text-ink', tile: 'border-[#315444] bg-[#20392f] text-[#66e7a1]' },
  ]
  return cards
})

const trainers = computed<any[]>(() => data.value?.trainers ?? [])
const atRisk = computed<any[]>(() => data.value?.atRisk.members ?? [])
const lastWorkout = (c: any) => (c.daysSinceWorkout == null ? 'No workout yet' : c.daysSinceWorkout === 0 ? 'Last workout today' : `Last workout ${c.daysSinceWorkout} day${c.daysSinceWorkout === 1 ? '' : 's'} ago`)

const reminded = ref<string[]>([])
const remind = ref<{ client: any; topic: 'workouts' | 'payment' } | null>(null)
const isReminded = (c: any, topic: string) => !!c.reminded || reminded.value.includes(`${c.memberId}:${topic}`)
function sent() {
  if (remind.value) reminded.value.push(`${remind.value.client.id}:${remind.value.topic}`)
}
/** The business payload has no phone number, so fetch it before opening the WhatsApp dialog. */
const phones = new Map<string, string>()
async function openRemind(c: any, topic: 'workouts' | 'payment') {
  if (!phones.has(c.memberId)) {
    try { phones.set(c.memberId, (await api(`/members/${c.memberId}`)).phone ?? '') } catch { phones.set(c.memberId, '') }
  }
  remind.value = { client: { id: c.memberId, name: c.name, phone: phones.get(c.memberId) ?? '', suggestedMessage: c.suggestedMessage }, topic }
}
const dueClass = (c: any) => (c.state === 'overdue' ? 'bg-[#452826] text-[#ff978e]' : 'bg-[#40341b] text-[#f3cb61]')
</script>

<template>
  <header class="flex flex-wrap items-center justify-between gap-4 group-data-[page=business]/workspace:rounded-2xl group-data-[page=business]/workspace:border group-data-[page=business]/workspace:border-edge group-data-[page=business]/workspace:bg-linear-to-r group-data-[page=business]/workspace:from-[#282419] group-data-[page=business]/workspace:via-[#212124] group-data-[page=business]/workspace:to-[#1b1b1e] group-data-[page=business]/workspace:p-4 group-data-[page=business]/workspace:shadow-business-header sm:group-data-[page=business]/workspace:px-5">
    <div class="flex items-center gap-3.5"><span class="grid size-11 shrink-0 place-items-center rounded-xl bg-linear-to-br from-[#e9c44a] to-[#b88911] text-black shadow-[0_5px_20px_#d5a51f40]"><Icon name="home" :size="22" /></span>
      <div><h1 class="text-[27px] leading-tight font-extrabold tracking-[-.04em]">Business</h1><p class="mt-1 flex items-center gap-1.5 text-sm text-muted"><Icon name="calendar" :size="15" /><time :datetime="todayIso">{{ todayText }}</time> · {{ session.gymName }}</p></div>
    </div>
    <button v-if="can.manageMembers() && can.writable()" type="button" :class="primary" @click="addMember"><Icon name="plus" :size="18" />Add member</button>
  </header>

  <p v-if="!owner" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">The business overview is for the gym owner and admins.</p>
  <p v-else-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
  <div v-else-if="loading" class="space-y-5" aria-busy="true" aria-label="Loading business overview">
    <div class="grid grid-cols-1 gap-4 min-[440px]:grid-cols-2 xl:grid-cols-4"><div v-for="n in 4" :key="n" class="h-[116px] animate-pulse rounded-2xl bg-white/5" /></div>
    <div class="grid gap-4 xl:grid-cols-[minmax(0,1.55fr)_minmax(0,1fr)]"><div class="h-80 animate-pulse rounded-2xl bg-white/5" /><div class="h-80 animate-pulse rounded-2xl bg-white/5" /></div>
  </div>
  <template v-else-if="data">
    <div class="grid grid-cols-1 gap-4 min-[440px]:grid-cols-2 xl:grid-cols-4">
      <article v-for="card in summary" :key="card.label" :class="`${bordered} min-h-[116px] bg-linear-to-br p-4 shadow-business-card ${card.featured ? 'border-[#6a552e] from-[#342b19] via-[#28231a] to-panel' : 'from-[#26262a] to-[#1d1d20]'}`">
        <div class="flex items-start justify-between gap-2"><div><h2 class="text-sm font-semibold text-muted">{{ card.label }}</h2><p :class="`mt-1 text-[29px] leading-none font-extrabold tracking-[-.04em] tabular-nums ${card.tone}`">{{ card.value }}</p></div><span :class="`grid size-9 shrink-0 place-items-center rounded-[10px] border ${card.tile}`"><Icon :name="card.icon" :size="18" /></span></div>
        <p :class="`mt-2 flex items-center gap-1.5 text-sm ${card.trend ? 'font-semibold text-[#66e7a1]' : 'text-muted'}`"><Icon v-if="card.trend" name="line" :size="14" />{{ card.detail }}</p>
      </article>
    </div>
    <Section>Analytics &amp; insights</Section>
    <div class="grid items-start gap-4 xl:grid-cols-[minmax(0,1.55fr)_minmax(0,1fr)]">
      <FeesChart :months="months" />
      <Panel title="Trainers">
        <template #action><button type="button" :class="button" @click="router.push('/trainer-performance')">Details<Icon name="right" :size="15" /></button></template>
        <p v-if="!trainers.length" class="p-5 text-sm text-muted">No trainers yet. Add a trainer to see how your team is doing.</p>
        <div v-else class="divide-y divide-edge">
          <div v-for="t in trainers" :key="t.id" class="flex items-center justify-between gap-4 px-4 py-3 sm:px-5">
            <div class="min-w-0"><p class="text-sm font-bold">{{ t.name }}</p><p class="text-sm leading-5 text-muted">{{ t.clients }} {{ t.clients === 1 ? 'client' : 'clients' }} · {{ t.workoutPercent }}% workouts done · {{ t.awayClientsReminded }} of {{ t.awayClients }} away reminded</p></div>
            <div class="flex shrink-0 items-center gap-3"><span class="text-base font-bold tabular-nums">{{ t.score ?? '—' }}</span><span class="hidden h-1.5 w-16 rounded-full bg-[#35353a] sm:block" aria-hidden="true"><span :class="`block h-full rounded-full ${(t.score ?? 0) >= 40 ? 'bg-gold' : 'bg-[#ed695f]'}`" :style="{ width: `${t.score ?? 0}%` }" /></span></div>
          </div>
        </div>
      </Panel>
    </div>
    <Section>Member follow-up</Section>
    <div class="grid gap-4 xl:grid-cols-2">
      <Panel title="Members at risk">
        <template #action><button type="button" :class="button" @click="router.push('/clients')">All clients</button></template>
        <p v-if="!atRisk.length" class="p-5 text-sm text-muted">Nobody is at risk right now. Members who miss most of their week show up here, so you can call them first.</p>
        <ul v-else class="divide-y divide-edge">
          <li v-for="c in atRisk" :key="c.memberId" class="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 px-4 py-2.5 sm:px-5">
            <div><p class="text-sm font-bold">{{ c.name }}</p><p class="text-sm text-muted">{{ lastWorkout(c) }} · {{ c.trainerName ?? 'No trainer assigned' }}</p></div>
            <button v-if="can.coach()" type="button" :class="`${button} ${isReminded(c, 'workouts') ? 'text-[#66e7a1]' : ''}`" :aria-label="`${isReminded(c, 'workouts') ? 'Reminder prepared for' : 'Remind'} ${c.name} about workouts`" @click="openRemind(c, 'workouts')"><Icon :name="isReminded(c, 'workouts') ? 'check' : 'chat'" :size="15" />{{ isReminded(c, 'workouts') ? 'Prepared' : 'Remind' }}</button>
          </li>
        </ul>
      </Panel>
      <Panel title="Payments to collect">
        <template #action><span class="text-sm text-muted">{{ data?.paymentsToCollect.total ?? 0 }} {{ data?.paymentsToCollect.total === 1 ? 'member' : 'members' }}</span></template>
        <p v-if="!owing.length" class="p-5 text-sm text-muted">No payments to collect. Everyone is paid up for now.</p>
        <ul v-else class="divide-y divide-edge">
          <li v-for="c in owing" :key="c.memberId" class="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 px-4 py-2.5 sm:px-5">
            <div><p class="text-sm font-bold">{{ c.name }}</p><p class="text-sm text-muted">{{ c.planName ?? 'No plan' }} · {{ money(rupees(c.amountPaise ?? 0)) }}</p></div>
            <div class="flex flex-wrap items-center gap-2.5"><span :class="`rounded-full px-2.5 py-1 text-xs font-semibold ${dueClass(c)}`">{{ c.label }}</span>
              <button v-if="can.manageFees()" type="button" :class="`${button} ${isReminded(c, 'payment') ? 'text-[#66e7a1]' : ''}`" :aria-label="`${isReminded(c, 'payment') ? 'Reminder prepared for' : 'Remind'} ${c.name} about payment`" @click="openRemind(c, 'payment')"><Icon :name="isReminded(c, 'payment') ? 'check' : 'chat'" :size="15" />{{ isReminded(c, 'payment') ? 'Prepared' : 'Remind' }}</button></div>
          </li>
        </ul>
      </Panel>
    </div>
  </template>
  <RemindDialog :client="remind?.client ?? null" :topic="remind?.topic" @close="remind = null" @sent="sent" />
  <component :is="AddMemberDialog" v-if="adding && AddMemberDialog" @close="adding = false" @saved="added" />
</template>
