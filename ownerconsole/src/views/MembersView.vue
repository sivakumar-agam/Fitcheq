<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AddMemberDialog from '../figma/AddMemberDialog.vue'
import Icon from '../figma/Icon.vue'
import { notify } from '../figma/notice'
import type { IconName } from '../figma/paths'
import { avatar, kg, sinceLabel, type Membership } from '../figma/member-util'
import { button, primary } from '../figma/tokens'
import { api, can, session } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const route = useRoute()
const router = useRouter()
const filters = ['All members', 'Paid', 'Overdue', 'Due soon', 'Not set'] as const
type Filter = (typeof filters)[number]
const directoryGrid = '@5xl:grid-cols-[minmax(0,1.45fr)_minmax(0,1fr)_minmax(0,1fr)_minmax(0,.85fr)_44px]'

const query = ref('')
const filter = ref<Filter>(({ paid: 'Paid', overdue: 'Overdue', due_soon: 'Due soon' } as Record<string, Filter>)[String(route.query.fee ?? '')] ?? 'All members')
const trainerId = ref('')
const show = ref<'active' | 'frozen' | 'archived'>('active')
const adding = ref(route.query.add === '1' && can.manageMembers() && can.writable())

const { data, loading, error, reload } = useLoad(() => api('/members/directory', { query: { status: show.value, days: 14 } }))
const { data: staff } = useLoad(async () => (can.viewStaff() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
watch(show, reload)

const STATUS: Record<string, Membership> = { paid: 'Paid', overdue: 'Overdue', due_soon: 'Due soon', not_set: 'Not set' }
const rows = computed(() => (data.value?.members ?? []).map((m: any) => ({
  ...m,
  ms: { status: STATUS[m.membership.status] as Membership, text: m.membership.label as string },
  lastWorkout: m.activity.lastWorkoutDaysAgo === null ? 'No workout yet' : sinceLabel(m.activity.lastWorkoutOn),
  workouts: m.activity.workoutsPlanned ? ([m.activity.workoutsDone, m.activity.workoutsPlanned] as [number, number]) : null,
  workoutPercent: m.activity.workoutsPlanned ? Math.round((100 * m.activity.workoutsDone) / m.activity.workoutsPlanned) : null,
  mealPercent: m.activity.mealPercent as number | null,
})))
const count = (f: Filter) => (f === 'All members' ? rows.value.length : rows.value.filter((m: any) => m.ms.status === f).length)
const visible = computed(() => {
  const term = query.value.trim().toLowerCase()
  const digits = term.replace(/\D/g, '')
  return rows.value.filter((m: any) => (filter.value === 'All members' || m.ms.status === (filter.value as Membership)) &&
    (!trainerId.value || (trainerId.value === 'none' ? !m.trainerId : m.trainerId === trainerId.value)) &&
    (!term || m.name.toLowerCase().includes(term) || (digits && /^[+\d\s()-]+$/.test(term) && String(m.phone ?? '').replace(/\D/g, '').includes(digits))))
})
const metrics: { label: 'All members' | 'Paid' | 'Overdue' | 'Due soon'; title: string; icon: IconName }[] = [
  { label: 'All members', title: 'Total members', icon: 'users' },
  { label: 'Paid', title: 'Paid memberships', icon: 'check' },
  { label: 'Overdue', title: 'Overdue', icon: 'alert' },
  { label: 'Due soon', title: 'Due soon', icon: 'clock' },
]
const showFees = can.viewFees()
function clear() { query.value = ''; filter.value = 'All members'; trainerId.value = ''; show.value = 'active' }
function closeAdd() { adding.value = false; if (route.query.add) void router.replace({ query: {} }) }
function saved() { void reload(); notify('Member added.') }
const open = (id: string) => { void router.push(`/members/${id}`); scrollTo(0, 0) }
const select = 'min-h-11 max-w-full rounded-lg border border-edge bg-canvas px-3 text-sm text-ink'
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <section class="relative isolate overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#252117] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 440 210" class="pointer-events-none absolute -right-10 -bottom-24 -z-10 w-[460px] text-gold/20 sm:-right-5 sm:-bottom-16" fill="none" stroke="currentColor">
        <path v-for="n in [0, 24, 48, 72, 96]" :key="n" :transform="`translate(0 ${n})`" d="M0 116h104l60-54h106l70-62h100" />
      </svg>
      <div class="flex flex-wrap items-end justify-between gap-5">
        <div>
          <p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="users" :size="17" /> {{ session.gymName || 'Your gym' }} directory</p>
          <h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Members</h1>
          <p class="mt-2 text-sm leading-6 text-muted">Find member details, review workout activity, and track membership status.</p>
        </div>
        <button v-if="can.manageMembers() && can.writable()" :class="primary" @click="adding = true"><Icon name="plus" :size="18" />Add member</button>
      </div>
    </section>

    <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm text-gold">{{ error }}</p>

    <ul v-if="showFees" class="grid grid-cols-2 gap-3 sm:gap-4 @3xl:grid-cols-4" aria-label="Membership overview">
      <li v-for="metric in metrics" :key="metric.label" class="min-w-0">
        <button type="button" :aria-pressed="filter === metric.label" :class="`flex h-full w-full flex-wrap items-center justify-between gap-2 rounded-xl border p-3.5 text-left shadow-business-card transition-colors sm:p-4 ${filter === metric.label ? 'border-[#665323] bg-[#292419]' : 'border-edge bg-[#19191b] hover:border-[#665323]'}`" @click="filter = metric.label">
          <span><span class="block text-2xl font-bold tracking-tight tabular-nums">{{ loading ? '–' : count(metric.label) }}</span><span class="mt-0.5 block text-sm text-muted">{{ metric.title }}</span></span>
          <span class="grid size-9 shrink-0 place-items-center rounded-lg border border-[#534522] bg-[#302819] text-gold"><Icon :name="metric.icon" :size="17" /></span>
        </button>
      </li>
    </ul>

    <section aria-labelledby="directory-heading" class="rounded-2xl border border-edge bg-[#19191b] shadow-business-card">
      <header class="flex flex-wrap items-center justify-between gap-4 px-4 py-4 sm:px-5">
        <div><h2 id="directory-heading" class="text-lg font-bold tracking-tight">Member directory</h2><p class="mt-0.5 text-sm text-muted">Activity and membership at a glance</p></div>
        <div class="flex w-full flex-wrap items-center gap-2 sm:w-auto">
          <select v-if="can.viewStaff()" v-model="trainerId" :class="select" aria-label="Filter by trainer"><option value="">All trainers</option><option value="none">No trainer</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option></select>
          <select v-model="show" :class="select" aria-label="Member status"><option value="active">Active</option><option value="frozen">Frozen</option><option value="archived">Removed</option></select>
          <label class="flex min-h-11 w-full items-center gap-2.5 rounded-lg border border-edge bg-canvas px-3 text-gold focus-within:ring-2 focus-within:ring-gold sm:w-[280px]">
            <Icon name="search" :size="17" /><span class="sr-only">Search by name or phone</span>
            <input v-model="query" type="search" placeholder="Search by name or phone" class="w-full min-w-0 bg-transparent text-sm text-ink placeholder:text-muted focus-visible:outline-none" />
          </label>
        </div>
      </header>
      <div v-if="showFees" role="group" aria-label="Filter by membership status" class="flex flex-wrap gap-1.5 border-b border-edge px-4 pb-4 sm:px-5">
        <template v-for="option in filters" :key="option">
          <button v-if="option !== 'Not set' || count(option) > 0" :aria-pressed="filter === option" :class="`min-h-11 rounded-lg border px-3 text-sm font-semibold transition-colors ${filter === option ? 'border-[#665323] bg-[#332a17] text-gold' : 'border-transparent text-muted hover:bg-panel hover:text-ink'}`" @click="filter = option">{{ option }}</button>
        </template>
      </div>
      <div aria-hidden="true" :class="`hidden items-center gap-4 border-b border-edge bg-[#222224] px-5 py-3 text-sm font-semibold text-muted @5xl:grid ${directoryGrid}`">
        <span>Member</span><span>Workout activity</span><span>Weight profile</span><span>Membership</span><span />
      </div>

      <ul v-if="loading" class="divide-y divide-edge" aria-busy="true" aria-label="Loading members">
        <li v-for="n in 6" :key="n" class="flex items-center gap-3 px-4 py-3.5 sm:px-5"><span class="size-10 animate-pulse rounded-xl bg-white/5" /><span class="flex-1 space-y-2"><span class="block h-3 w-40 animate-pulse rounded bg-white/5" /><span class="block h-3 w-28 animate-pulse rounded bg-white/5" /></span><span class="h-8 w-24 animate-pulse rounded bg-white/5" /></li>
      </ul>
      <ul v-else-if="visible.length" class="divide-y divide-edge">
        <li v-for="member in visible" :key="member.id" :class="`grid grid-cols-[minmax(0,1fr)_44px] items-center gap-x-3 gap-y-3 px-4 py-3.5 transition-colors hover:bg-[#202022] sm:px-5 @5xl:gap-4 ${directoryGrid}`">
          <div class="flex min-w-0 items-center gap-3">
            <span aria-hidden="true" class="grid size-10 shrink-0 place-items-center rounded-xl border border-[#514527] bg-[#302819] text-sm font-bold text-gold">{{ avatar(member.name) }}</span>
            <div class="min-w-0 break-words"><p class="text-sm font-bold">{{ member.name }}</p><p class="mt-0.5 text-sm text-muted">{{ member.phone ?? 'No phone added' }}</p><p class="mt-0.5 text-sm text-muted">{{ member.trainerName ?? 'No trainer assigned' }}{{ member.dietLabel ? ` · ${member.dietLabel}` : '' }}</p></div>
          </div>
          <div class="col-span-2 grid gap-3 min-[480px]:grid-cols-3 @5xl:contents">
            <div class="min-w-0 text-sm">
              <p class="text-sm font-semibold text-muted @5xl:hidden">Workout activity</p>
              <p class="font-semibold">{{ member.lastWorkout ?? 'Not recorded' }}</p>
              <p class="mt-0.5 text-muted">{{ member.workouts ? `${member.workouts.join('/')} workouts` : '—' }}{{ member.mealPercent !== null ? ` · ${member.mealPercent}% meals` : '' }}</p>
              <span v-if="member.workoutPercent !== null" aria-hidden="true" class="mt-2 block h-1 w-20 max-w-full overflow-hidden rounded-full bg-edge"><span class="block h-full rounded-full bg-gold" :style="{ width: `${member.workoutPercent}%` }" /></span>
            </div>
            <div class="min-w-0 text-sm tabular-nums">
              <p class="text-sm font-semibold text-muted @5xl:hidden">Weight profile</p>
              <p class="font-semibold">{{ kg(member.weights.currentKg) }} <span class="font-normal text-muted">now</span></p>
              <p class="mt-0.5 text-muted">{{ kg(member.weights.idealKg) }} ideal · {{ kg(member.weights.targetKg) }} target</p>
            </div>
            <div>
              <p class="mb-1 text-sm font-semibold text-muted @5xl:hidden">Membership</p>
              <span :class="`inline-flex max-w-full items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${member.ms.status === 'Overdue' || member.ms.status === 'Due soon' ? 'border-[#665323] bg-[#332a17] text-gold' : 'border-edge bg-[#242426] text-ink'}`">
                <Icon :name="member.ms.status === 'Paid' ? 'check' : member.ms.status === 'Overdue' ? 'alert' : 'clock'" :size="14" />{{ showFees ? member.ms.text : (member.status === 'frozen' ? 'Frozen' : 'Active') }}
              </span>
            </div>
          </div>
          <button :id="`open-member-${member.id}`" type="button" :aria-label="`View ${member.name}`" :class="`${button} col-start-2 row-start-1 size-11 px-0 text-gold @5xl:col-start-5`" @click="open(member.id)"><Icon name="right" :size="17" /></button>
        </li>
      </ul>
      <div v-else class="px-5 py-10 text-center">
        <p class="font-semibold">{{ rows.length ? 'No members found' : 'No members yet' }}</p>
        <p class="mt-1 text-sm text-muted">{{ rows.length ? 'Try a different search or clear the filters.' : 'Add your first member. They get a link to set a password and see their plan in the member app.' }}</p>
        <button v-if="rows.length" :class="`${button} mt-4`" @click="clear">Clear filters</button>
        <button v-else-if="can.manageMembers() && can.writable()" :class="`${primary} mt-4`" @click="adding = true"><Icon name="plus" :size="18" />Add the first member</button>
      </div>
      <footer class="flex flex-wrap justify-between gap-2 border-t border-edge px-4 py-3 text-sm text-muted sm:px-5"><p role="status">Showing {{ visible.length }} of {{ rows.length }} members</p><p>Workout and meal totals cover 14 days</p></footer>
    </section>
  </div>
  <AddMemberDialog v-if="adding" @close="closeAdd" @saved="saved" />
</template>
