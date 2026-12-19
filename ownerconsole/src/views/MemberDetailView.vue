<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Dialog from '../figma/Dialog.vue'
import MIcon from '../figma/MIcon.vue'
import MemberActivityCalendar from '../figma/member-activity-calendar.vue'
import MemberCard from '../figma/member-card.vue'
import MemberInviteLink from '../figma/member-invite-link.vue'
import MemberPaymentReminder from '../figma/member-payment-reminder.vue'
import MemberWeightChart from '../figma/member-weight-chart.vue'
import { notify } from '../figma/notice'
import { asDate, avatar, dateLabel, dietLabel, kg, membership, methodLabel, offset, todayKey, weekStart } from '../figma/member-util'
import { mButton, mField, mNotice, mPrimary } from '../figma/member-ui'
import { rupees } from '../figma/tokens'
import RemindDialog from '../components/RemindDialog.vue'
import { api, can, errorText } from '../lib/api'
import { MEAL_SLOTS, money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const route = useRoute()
const router = useRouter()
const id = route.params.id as string
const { data: m, loading, error, reload } = useLoad(() => api(`/members/${id}`))
const { data: staff } = useLoad(async () => (can.viewStaff() ? (await api<any[]>('/staff')).filter((s) => s.role === 'trainer' && s.active) : []))
const { data: feePlans } = useLoad(async () => (can.viewFees() ? (await api<any[]>('/fee-plans')).filter((p) => p.active) : []))
const { data: library } = useLoad(async () => (can.coach() ? await api('/library') : { workouts: [], dietTemplates: [] }))

const coach = can.coach()
const planEditable = computed(() => coach && can.writable())
const canEditProfile = computed(() => can.manageMembers() && can.writable())
const canLogWeight = computed(() => (can.manageMembers() || can.coach()) && can.writable())
const views = computed(() => [
  ...(coach ? [['Diet & workouts', 'calendar'] as const] : []),
  ['Progress', 'chart'] as const,
  ...(can.viewFees() ? [['Membership', 'wallet'] as const] : []),
])
const view = ref<string>(route.query.tab === 'payments' && can.viewFees() ? 'Membership' : coach && route.query.tab !== 'progress' ? 'Diet & workouts' : 'Progress')

/* ---------------------------------------------------------------- plan, by day */
type Meal = { description: string; calories: string; protein: string }
type Draft = { meals: Meal[]; title: string; details: string; note: string }
const today = todayKey()
const day = ref(today)
const planDays = ref<Record<string, any>>({})
const planRange = ref<{ from: string; to: string } | null>(null)
const planError = ref('')
const planLoading = ref(coach)
const drafts = reactive<Record<string, Draft>>({})
const dayError = ref('')
const saving = ref(false)

const blankDraft = (): Draft => ({ meals: MEAL_SLOTS.map(() => ({ description: '', calories: '', protein: '' })), title: '', details: '', note: '' })
function fromServer(date: string): Draft {
  const d = planDays.value[date]
  const out = blankDraft()
  if (!d) return out
  for (const meal of d.meals) out.meals[meal.slot - 1] = { description: meal.description ?? '', calories: meal.calories ?? '', protein: meal.proteinG ?? '' } as Meal
  out.title = d.workout?.title ?? ''
  out.details = d.workout?.details ?? ''
  out.note = d.workout?.note ?? ''
  return out
}
const resolved = (date: string) => drafts[date] ?? fromServer(date)
const plan = computed(() => resolved(day.value))
const mealCount = (p: Draft) => p.meals.filter((x) => x.description.trim() || x.calories !== '' || x.protein !== '').length
const startOfWeek = computed(() => weekStart(day.value))
const serverDay = computed(() => planDays.value[day.value])

async function loadPlan(force = false) {
  if (!coach) return
  const ws = startOfWeek.value
  const r = planRange.value
  if (!force && r && r.from <= ws && r.to >= offset(ws, 13)) return
  const from = offset(ws, -14), to = offset(ws, 20)
  planLoading.value = !r
  planError.value = ''
  try {
    const result = await api(`/members/${id}/plan`, { query: { from, to } })
    planDays.value = Object.fromEntries(result.days.map((d: any) => [d.date, d]))
    planRange.value = { from, to }
  } catch (e) { planError.value = errorText(e) } finally { planLoading.value = false }
}
watch(startOfWeek, () => loadPlan())

function editPlan(change: Partial<Draft>) { drafts[day.value] = { ...JSON.parse(JSON.stringify(plan.value)), ...change } }
function setMeal(index: number, key: keyof Meal, value: string) {
  editPlan({ meals: plan.value.meals.map((meal, i) => (i === index ? { ...meal, [key]: value } : { ...meal })) })
}
async function saveDay(date = day.value) {
  const d = resolved(date)
  const bad = d.meals.findIndex((x) => !x.description.trim() && (x.calories !== '' || x.protein !== ''))
  if (bad >= 0) { dayError.value = `${MEAL_SLOTS[bad]}: add the items, or clear the numbers.`; return false }
  dayError.value = ''
  saving.value = true
  try {
    const meals = d.meals.map((x, i) => ({ slot: i + 1, description: x.description.trim(), calories: x.calories === '' ? undefined : Number(x.calories), proteinG: x.protein === '' ? undefined : Number(x.protein) })).filter((x) => x.description)
    await api(`/members/${id}/plan/${date}`, { method: 'PUT', body: { meals, workout: d.title.trim() ? { title: d.title.trim(), details: d.details, ...(d.note.trim() ? { note: d.note.trim() } : {}) } : null } })
    delete drafts[date]
    await loadPlan(true)
    void loadProgress()
    return true
  } catch (e) { dayError.value = errorText(e); return false } finally { saving.value = false }
}
async function submitDay() { if (await saveDay()) notify('Daily plan saved.') }

/* marks (had / skipped, done / skipped): allowed for the last 7 days only */
const canMark = computed(() => planEditable.value && day.value <= today && day.value >= offset(today, -7))
async function mark(path: string, status: string | null) {
  dayError.value = ''
  try {
    await api(`/members/${id}/marks/${day.value}/${path}`, { method: 'PUT', body: { status } })
    await loadPlan(true)
    void loadProgress()
  } catch (e) { dayError.value = errorText(e) }
}
const mealMark = (slot: number) => serverDay.value?.meals.find((x: any) => x.slot === slot)
const dirtyDay = computed(() => !!drafts[day.value])

/* ---------------------------------------------------------------- progress: consistency and the month card */
const progressData = ref<any>(null)
const stamp = ref(0)
async function loadProgress() {
  if (!coach) return
  for (let attempt = 0; attempt < 2; attempt++) {
    try { progressData.value = await api(`/members/${id}/progress`); stamp.value++; return } catch { await new Promise((r) => setTimeout(r, 1500)) }
  }
}
const last14 = computed(() => progressData.value?.consistency)
const month = computed(() => progressData.value?.month)
const lastWorkoutText = computed(() => {
  const n = last14.value?.lastWorkoutDaysAgo
  return n === null || n === undefined ? 'No workout yet' : n === 0 ? 'Today' : n === 1 ? 'Yesterday' : `${n} days ago`
})
const pct = (v: number | null | undefined) => (v === null || v === undefined ? '—' : `${v}%`)

/* ---------------------------------------------------------------- body figures */
const weights = computed(() => (progressData.value?.weights ?? m.value?.weights ?? []).map((w: any) => ({ date: w.onDate, value: w.weightKg })).sort((a: any, b: any) => a.date.localeCompare(b.date)) as { date: string; value: number }[])
const current = computed<number | null>(() => m.value?.currentWeightKg ?? weights.value[weights.value.length - 1]?.value ?? null)
const startWeight = computed<number | null>(() => m.value?.startWeightKg ?? weights.value[0]?.value ?? null)
const target = computed<number | null>(() => m.value?.targetWeightKg ?? null)
const delta = computed(() => (current.value !== null && startWeight.value !== null ? current.value - startWeight.value : undefined))
const remaining = computed(() => (target.value !== null && current.value !== null ? Math.abs(target.value - current.value) : undefined))
const progress = computed(() => (target.value !== null && delta.value !== undefined && startWeight.value !== null && target.value !== startWeight.value ? Math.max(0, Math.min(100, Math.round((delta.value / (target.value - startWeight.value)) * 100))) : undefined))
const ms = computed(() => membership(m.value?.paidUntil))
const latestPayment = computed(() => m.value?.payments?.[0])
const heading = ref<HTMLElement>()

/* ---------------------------------------------------------------- dialogs */
type Action = 'profile' | 'goal' | 'reminder' | 'paymentReminder' | 'weight' | 'payment' | 'template' | 'copy' | 'remove'
const action = ref<Action | null>(null)
const { busy, error: dialogError, run } = useAction()
const profile = reactive({ name: '', email: '', trainerId: '', dietType: 'veg', feePlanId: '', status: 'active', notes: '' })
const goal = reactive({ goal: '', heightCm: '' as number | '', start: '' as number | '', ideal: '' as number | '', target: '' as number | '' })
const wForm = reactive({ kg: '' as number | '', onDate: today })
const pay = reactive({ feePlanId: '', amount: '' as number | '', paidOn: today, paidThrough: '', method: 'upi', reference: '' })
const tpl = reactive({ templateId: '', days: 1, variant: 'veg', overwrite: false })
const copy = reactive({ dates: [] as string[], overwrite: false })
const inviteToken = ref('')

function addMonths(dayKey: string, months: number) {
  const d = asDate(dayKey)
  const dom = d.getUTCDate()
  d.setUTCDate(1)
  d.setUTCMonth(d.getUTCMonth() + months)
  d.setUTCDate(Math.min(dom, new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 0)).getUTCDate()))
  return d.toISOString().slice(0, 10)
}
function suggestThrough() {
  const plan = feePlans.value?.find((p: any) => p.id === pay.feePlanId)
  if (!plan) return
  const start = m.value.paidUntil && m.value.paidUntil >= pay.paidOn ? offset(m.value.paidUntil, 1) : pay.paidOn
  pay.paidThrough = offset(addMonths(start, plan.months), -1)
}
function pickPlan() {
  const plan = feePlans.value?.find((p: any) => p.id === pay.feePlanId)
  if (plan) pay.amount = rupees(plan.pricePaise)
  suggestThrough()
}
function open(next: Action) {
  dialogError.value = ''
  const x = m.value
  if (next === 'profile') Object.assign(profile, { name: x.name, email: x.email ?? '', trainerId: x.trainerId ?? '', dietType: x.dietType, feePlanId: x.feePlanId ?? '', status: x.status, notes: x.notes ?? '' })
  if (next === 'goal') Object.assign(goal, { goal: x.goal ?? '', heightCm: x.heightCm ?? '', start: startWeight.value ?? '', ideal: x.idealWeightKg ?? '', target: x.targetWeightKg ?? '' })
  if (next === 'weight') Object.assign(wForm, { kg: '', onDate: today })
  if (next === 'payment') {
    Object.assign(pay, { feePlanId: x.feePlanId ?? '', amount: x.feePlan ? rupees(x.feePlan.pricePaise) : '', paidOn: today, paidThrough: '', method: 'upi', reference: '' })
    suggestThrough()
  }
  if (next === 'template') Object.assign(tpl, { templateId: library.value?.dietTemplates[0]?.id ?? '', days: 1, variant: x.dietType, overwrite: false })
  if (next === 'copy') Object.assign(copy, { dates: [], overwrite: false })
  action.value = next
}
const closeDialog = () => { action.value = null }
const tplPicked = computed(() => library.value?.dietTemplates.find((t: any) => t.id === tpl.templateId))

async function submitDialog() {
  const kind = action.value!
  const num = (v: number | '') => (v === '' ? undefined : Number(v))
  let message = ''
  const ok = await run(async () => {
    if (kind === 'profile') {
      await api(`/members/${id}`, { method: 'PATCH', body: { name: profile.name.trim(), ...(profile.email.trim() ? { email: profile.email.trim() } : {}), dietType: profile.dietType, status: profile.status, notes: profile.notes, trainerId: profile.trainerId || null, feePlanId: profile.feePlanId || null } })
      message = 'Member details updated.'
    } else if (kind === 'goal') {
      if (can.manageMembers()) {
        await api(`/members/${id}`, { method: 'PATCH', body: { goal: goal.goal.trim(), ...(goal.heightCm !== '' ? { heightCm: Number(goal.heightCm) } : {}), idealWeightKg: num(goal.ideal) ?? null, targetWeightKg: num(goal.target) ?? null, ...(goal.start !== '' ? { startWeightKg: Number(goal.start) } : {}) } })
      } else {
        await api(`/members/${id}/goal`, { method: 'PUT', body: { idealWeightKg: num(goal.ideal) ?? null, targetWeightKg: num(goal.target) ?? null, goal: goal.goal.trim(), ...(goal.start !== '' ? { startWeightKg: Number(goal.start) } : {}) } })
      }
      message = 'Body and goal updated.'
    } else if (kind === 'weight') {
      await api(`/members/${id}/weights`, { body: { weightKg: Number(wForm.kg), onDate: wForm.onDate } })
      message = 'Weight logged.'
    } else if (kind === 'payment') {
      if (pay.paidThrough && pay.paidThrough < pay.paidOn) throw new Error('Paid-through date must be on or after the payment date.')
      const plan = feePlans.value?.find((p: any) => p.id === pay.feePlanId)
      if (!pay.paidThrough && !plan && !m.value.feePlan) throw new Error('Choose a plan or give the paid-through date.')
      await api(`/members/${id}/payments`, { body: { amountPaise: Math.round(Number(pay.amount) * 100), method: pay.method, paidOn: pay.paidOn, reference: pay.reference.trim() || undefined, ...(pay.feePlanId ? { feePlanId: pay.feePlanId } : {}), ...(pay.paidThrough ? { paidThrough: pay.paidThrough } : { months: plan?.months }) } })
      message = 'Payment recorded.'
    } else if (kind === 'template') {
      if (!tpl.templateId) throw new Error('Choose a template.')
      if (drafts[day.value] && !(await saveDay())) throw new Error(dayError.value)
      const r = await api(`/members/${id}/plan/apply-template`, { body: { templateId: tpl.templateId, startDate: day.value, days: tpl.days, overwrite: tpl.overwrite, ...(tplPicked.value?.weeks ? { variant: tpl.variant } : {}) } })
      for (const d of r.applied ?? []) delete drafts[d]
      message = r.applied?.length ? `Meals filled for ${r.applied.length} ${r.applied.length === 1 ? 'day' : 'days'}${r.skipped?.length ? `; kept ${r.skipped.length} that already had meals` : ''}.` : 'No days were changed: they already have meals. Tick "Replace days that already have a plan" to overwrite them.'
      await loadPlan(true)
    } else if (kind === 'copy') {
      if (!copy.dates.length) throw new Error('Choose at least one day.')
      if (dirtyDay.value && !(await saveDay())) throw new Error(dayError.value)
      const r = await api(`/members/${id}/plan/copy`, { body: { fromDate: day.value, toDates: copy.dates, overwrite: copy.overwrite } })
      for (const d of r.copied ?? []) delete drafts[d]
      message = `Plan copied to ${r.copied.length} ${r.copied.length === 1 ? 'day' : 'days'}${r.skipped.length ? `; kept ${r.skipped.length} that already had a plan` : ''}.`
      await loadPlan(true)
    } else if (kind === 'remove') {
      await api(`/members/${id}`, { method: 'DELETE' })
    }
  })
  if (!ok) return
  action.value = null
  if (kind === 'remove') { notify('Member removed from the directory.'); await router.replace('/members'); return }
  notify(message)
  if (kind === 'weight' || kind === 'profile' || kind === 'goal' || kind === 'payment') await reload()
  if (kind === 'weight' || kind === 'goal') void loadProgress()
  if (kind === 'payment') void loadPlan(false)
}
const dialogTitle: Record<Action, string> = { profile: 'Edit member', goal: 'Body and goal', reminder: 'WhatsApp reminder', paymentReminder: 'Payment reminder', weight: 'Log weight', payment: 'Record payment', template: 'Apply diet template', copy: 'Copy plan to other days', remove: 'Remove member?' }
const submitText: Record<string, string> = { remove: 'Confirm removal', copy: 'Copy plans', template: 'Fill meals', payment: 'Record payment' }

async function toggleLogin() {
  const enabling = !m.value.login.enabled
  if (await run(() => api(`/members/${id}/login`, { method: 'PUT', body: { enabled: enabling } }))) { notify(enabling ? 'App login switched on.' : 'App login switched off.'); await reload() }
}
async function newInvite() { if (await run(async () => (inviteToken.value = (await api(`/members/${id}/invite`, { method: 'POST' })).inviteToken))) await reload() }
function pickWorkout(workoutId: string) {
  const w = library.value?.workouts.find((x: any) => x.id === workoutId)
  if (w) editPlan({ title: w.name, details: w.details })
}

onMounted(() => { void loadPlan(); void loadProgress(); heading.value?.focus({ preventScroll: true }) })
watch(m, () => heading.value?.focus({ preventScroll: true }), { once: true })
const planChip = 'rounded-full border px-3 py-1'
const mLabel = 'block text-sm font-semibold'
const fieldMt = `${mField} mt-1.5`
</script>

<template>
  <div v-if="error" role="alert" :class="mNotice">{{ error }}</div>
  <div v-else-if="loading" class="space-y-5 pb-5" aria-busy="true" aria-label="Loading member">
    <div class="h-11 w-36 animate-pulse rounded-xl bg-white/5" /><div class="h-40 animate-pulse rounded-2xl bg-white/5" /><div class="h-12 animate-pulse rounded-xl bg-white/5" /><div class="h-72 animate-pulse rounded-2xl bg-white/5" />
  </div>
  <div v-else-if="m" class="@container space-y-5 pb-5">
    <button type="button" :class="`${mButton} text-gold`" @click="router.push('/members')"><MIcon name="back" />All members</button>
    <header class="rounded-2xl border border-edge bg-linear-to-r from-[#302717] via-[#242019] to-panel p-4 shadow-business-header sm:p-6">
      <div class="flex flex-wrap items-center justify-between gap-4">
        <div class="flex min-w-0 items-start gap-3 sm:gap-4">
          <span class="grid size-12 shrink-0 place-items-center rounded-xl border border-gold/40 bg-gold/10 text-lg font-bold text-gold sm:size-15">{{ avatar(m.name) }}</span>
          <div class="min-w-0">
            <p class="text-sm font-semibold text-gold">Member profile · #{{ m.memberNo }}</p>
            <h1 ref="heading" tabindex="-1" class="mt-1 text-3xl font-extrabold tracking-tight wrap-break-word sm:text-4xl">{{ m.name }}</h1>
            <p class="mt-1.5 text-sm text-muted">{{ [dietLabel(m.dietType), m.goal, m.heightCm && `${m.heightCm} cm`, m.trainer ? `Trainer: ${m.trainer.name}` : 'No trainer assigned'].filter(Boolean).join(' · ') }}</p>
            <a v-if="m.phone" class="inline-flex min-h-11 items-center text-sm font-semibold text-gold underline underline-offset-4" :href="`tel:${m.phone.replace(/[^\d+]/g, '')}`">{{ m.phone }}</a>
          </div>
        </div>
        <div class="flex flex-wrap gap-2">
          <button v-if="coach && can.writable()" type="button" :class="mButton" @click="open('reminder')"><MIcon name="chat" />WhatsApp reminder</button>
          <button v-if="canEditProfile || (coach && can.writable())" type="button" :class="mButton" @click="open('goal')">Body and goal</button>
          <button v-if="canEditProfile" type="button" :class="mButton" @click="open('profile')">Edit profile</button>
        </div>
      </div>
      <div class="mt-3 flex flex-wrap gap-2 text-sm">
        <span v-if="can.viewFees()" :class="`${planChip} border-gold/35 bg-gold/10 text-gold`">{{ m.paidUntil ? ms.text : 'Membership not set' }}</span>
        <span v-if="m.status !== 'active'" :class="`${planChip} border-edge bg-canvas text-muted`">{{ m.status === 'frozen' ? 'Frozen' : 'Removed' }}</span>
        <span v-if="coach && progressData" :class="`${planChip} border-edge bg-canvas text-muted`">Last workout: {{ lastWorkoutText }}</span>
      </div>
    </header>

    <nav aria-label="Member views" class="flex flex-wrap gap-1 rounded-xl border border-edge bg-panel p-1.5">
      <button v-for="[name, icon] in views" :key="name" type="button" :aria-pressed="view === name" :class="`inline-flex min-h-11 items-center gap-2 rounded-lg px-3 text-sm font-semibold ${view === name ? 'bg-gold text-[#151105]' : 'text-muted hover:bg-canvas hover:text-ink'}`" @click="view = name"><MIcon :name="icon" />{{ name }}</button>
    </nav>

    <!-- Diet and workouts -->
    <template v-if="view === 'Diet & workouts'">
      <p v-if="planError" role="alert" :class="mNotice">{{ planError }}</p>
      <MemberCard title="Planning week">
        <template #action>
          <div class="flex flex-wrap items-center gap-2">
            <button type="button" aria-label="Previous week" :class="`${mButton} size-11 px-0`" @click="day = offset(day, -7)"><MIcon name="back" /></button>
            <button type="button" :class="mButton" @click="day = today">Today</button>
            <button type="button" aria-label="Next week" :class="`${mButton} size-11 px-0`" @click="day = offset(day, 7)"><MIcon name="next" /></button>
          </div>
        </template>
        <div class="mb-3 flex flex-wrap items-center justify-between gap-2 text-sm"><p class="font-semibold">{{ dateLabel(startOfWeek, { day: 'numeric', month: 'short' }) }} – {{ dateLabel(offset(startOfWeek, 6)) }}</p></div>
        <div class="grid grid-cols-2 gap-2 min-[420px]:grid-cols-4 @3xl:grid-cols-7">
          <button v-for="i in 7" :key="i" type="button" :aria-pressed="day === offset(startOfWeek, i - 1)" :class="`min-h-18 min-w-0 rounded-xl border p-2 text-left text-sm ${day === offset(startOfWeek, i - 1) ? 'border-gold/50 bg-gold/10 text-gold' : 'border-edge bg-canvas hover:border-gold/35'}`" @click="day = offset(startOfWeek, i - 1)">
            <span class="block font-bold">{{ dateLabel(offset(startOfWeek, i - 1), { weekday: 'short', day: 'numeric' }) }}</span>
            <span class="mt-1 block wrap-break-word text-muted">{{ mealCount(resolved(offset(startOfWeek, i - 1))) ? `${mealCount(resolved(offset(startOfWeek, i - 1)))} meals` : 'No meals' }} · {{ resolved(offset(startOfWeek, i - 1)).title || 'Rest' }}</span>
          </button>
        </div>
      </MemberCard>

      <form class="grid items-start gap-5 @5xl:grid-cols-[minmax(0,1.5fr)_minmax(0,1fr)]" @submit.prevent="submitDay">
        <MemberCard :title="`Meals · ${dateLabel(day, { weekday: 'short', day: 'numeric', month: 'short' })}`">
          <template #action><button v-if="planEditable && library?.dietTemplates.length" type="button" :class="mButton" @click="open('template')"><MIcon name="copy" />Apply template</button></template>
          <div v-if="planLoading" class="space-y-3" aria-busy="true"><div v-for="n in 5" :key="n" class="h-14 animate-pulse rounded-xl bg-white/5" /></div>
          <template v-else>
            <p class="mb-2 text-sm text-muted">{{ dietLabel(m.dietType) || 'Diet not set' }} · {{ mealCount(plan) }} of 5 meals planned <template v-if="dirtyDay">· Unsaved changes</template></p>
            <div class="divide-y divide-edge">
              <div v-for="(label, index) in MEAL_SLOTS" :key="label" class="grid items-start gap-2 py-3 @2xl:grid-cols-[minmax(6rem,.65fr)_minmax(0,2fr)_minmax(0,1fr)]">
                <div>
                  <p class="text-sm font-bold">{{ label }}</p><time class="text-sm text-muted">{{ ['08:00', '11:00', '13:30', '17:00', '20:30'][index] }}</time>
                  <div v-if="mealMark(index + 1)" class="mt-1.5 flex gap-1">
                    <button type="button" :aria-pressed="mealMark(index + 1).status === 'had'" :disabled="!canMark" :title="canMark ? 'Mark as had' : 'Marks can be made for the last 7 days'" :class="`min-h-8 rounded-md border px-2 text-xs font-semibold disabled:opacity-60 ${mealMark(index + 1).status === 'had' ? 'border-gold/50 bg-gold/10 text-gold' : 'border-edge text-muted hover:text-ink'}`" @click="mark(`meals/${index + 1}`, mealMark(index + 1).status === 'had' ? null : 'had')">Had</button>
                    <button type="button" :aria-pressed="mealMark(index + 1).status === 'skipped'" :disabled="!canMark" :title="canMark ? 'Mark as skipped' : 'Marks can be made for the last 7 days'" :class="`min-h-8 rounded-md border px-2 text-xs font-semibold disabled:opacity-60 ${mealMark(index + 1).status === 'skipped' ? 'border-gold/50 bg-gold/10 text-gold' : 'border-edge text-muted hover:text-ink'}`" @click="mark(`meals/${index + 1}`, mealMark(index + 1).status === 'skipped' ? null : 'skipped')">Skipped</button>
                  </div>
                </div>
                <textarea :aria-label="`${label} items and quantity`" :class="`${mField} resize-y py-2.5`" rows="1" placeholder="Items and quantity" maxlength="300" :disabled="!planEditable" :value="plan.meals[index].description" @input="setMeal(index, 'description', ($event.target as HTMLTextAreaElement).value)" />
                <div class="grid grid-cols-2 gap-1.5">
                  <input :aria-label="`${label} calories`" type="number" min="0" max="5000" step="1" :class="`${mField} px-1.5`" placeholder="kcal" :disabled="!planEditable" :value="plan.meals[index].calories" @input="setMeal(index, 'calories', ($event.target as HTMLInputElement).value)" />
                  <input :aria-label="`${label} protein grams`" type="number" min="0" max="500" step=".01" :class="`${mField} px-1.5`" placeholder="g protein" :disabled="!planEditable" :value="plan.meals[index].protein" @input="setMeal(index, 'protein', ($event.target as HTMLInputElement).value)" />
                </div>
              </div>
            </div>
          </template>
        </MemberCard>
        <div class="space-y-5">
          <MemberCard title="Workout plan">
            <div class="space-y-3">
              <label v-if="planEditable && library?.workouts.length" :class="mLabel">From the library<select :class="fieldMt" @change="pickWorkout(($event.target as HTMLSelectElement).value); ($event.target as HTMLSelectElement).value = ''"><option value="">Choose a workout to copy</option><option v-for="w in library.workouts" :key="w.id" :value="w.id">{{ w.name }}</option></select></label>
              <label :class="mLabel">Title<input :class="fieldMt" placeholder="Leave blank for a rest day" maxlength="120" :disabled="!planEditable" :value="plan.title" @input="editPlan({ title: ($event.target as HTMLInputElement).value })" /></label>
              <label :class="mLabel">Exercises · one per line<textarea :class="`${fieldMt} resize-y py-2.5`" rows="3" maxlength="4000" placeholder="Squat | 4 × 10" :disabled="!planEditable" :value="plan.details" @input="editPlan({ details: ($event.target as HTMLTextAreaElement).value })" /></label>
              <label :class="mLabel">Note for the member<input :class="fieldMt" placeholder="Optional" maxlength="500" :disabled="!planEditable" :value="plan.note" @input="editPlan({ note: ($event.target as HTMLInputElement).value })" /></label>
              <div v-if="serverDay?.workout" class="flex flex-wrap items-center gap-2 text-sm">
                <span class="text-muted">Today's mark:</span>
                <button type="button" :aria-pressed="serverDay.workout.status === 'done'" :disabled="!canMark" :class="`min-h-8 rounded-md border px-2 text-xs font-semibold disabled:opacity-60 ${serverDay.workout.status === 'done' ? 'border-gold/50 bg-gold/10 text-gold' : 'border-edge text-muted hover:text-ink'}`" @click="mark('workout', serverDay.workout.status === 'done' ? null : 'done')">Done</button>
                <button type="button" :aria-pressed="serverDay.workout.status === 'skipped'" :disabled="!canMark" :class="`min-h-8 rounded-md border px-2 text-xs font-semibold disabled:opacity-60 ${serverDay.workout.status === 'skipped' ? 'border-gold/50 bg-gold/10 text-gold' : 'border-edge text-muted hover:text-ink'}`" @click="mark('workout', serverDay.workout.status === 'skipped' ? null : 'skipped')">Skipped</button>
              </div>
              <p v-if="dayError" role="alert" class="text-sm text-gold">{{ dayError }}</p>
              <div v-if="planEditable" class="flex flex-wrap gap-2">
                <button type="submit" :class="mPrimary" :disabled="saving"><MIcon name="check" />{{ saving ? 'Saving…' : 'Save day' }}</button>
                <button type="button" :class="mButton" @click="open('copy')"><MIcon name="copy" />Copy to other days</button>
              </div>
              <p v-else class="text-sm text-muted">Plans can be changed by the owner, admin or the member's trainer.</p>
            </div>
          </MemberCard>
        </div>
      </form>

      <MemberCard title="Next 3 days">
        <div class="grid gap-2 min-[600px]:grid-cols-3">
          <button v-for="i in 3" :key="i" type="button" class="min-h-11 rounded-xl border border-edge bg-canvas p-3 text-left hover:border-gold/45" @click="day = offset(day, i)">
            <span class="block text-sm font-bold">{{ dateLabel(offset(day, i), { weekday: 'long', day: 'numeric', month: 'short' }) }}</span>
            <span class="mt-1 block text-sm text-muted">{{ mealCount(resolved(offset(day, i))) }} meals · {{ resolved(offset(day, i)).title || 'Rest day' }}</span>
          </button>
        </div>
      </MemberCard>
    </template>

    <!-- Progress -->
    <template v-if="view === 'Progress'">
      <div class="grid grid-cols-2 gap-3 @3xl:grid-cols-5">
        <div v-for="[label, value] in [['Current', kg(current)], ['Ideal', kg(m.idealWeightKg)], ['Target', kg(target)], ['Starting weight', kg(startWeight)], ['BMI', m.bmi ?? '—']]" :key="label" class="min-w-0 rounded-2xl border border-edge bg-panel p-4 shadow-business-card">
          <p class="text-sm text-muted">{{ label }}</p>
          <p :class="`mt-1 text-xl font-extrabold tabular-nums ${label === 'Current' ? 'text-gold' : ''}`">{{ value }}</p>
          <p v-if="label === 'BMI' && m.healthyRangeKg" class="mt-1 text-sm text-muted">Reference range {{ Math.round(m.healthyRangeKg[0]) }}–{{ Math.round(m.healthyRangeKg[1]) }} kg</p>
        </div>
      </div>
      <MemberCard v-if="progress !== undefined" title="Toward the target">
        <div class="flex flex-wrap items-baseline justify-between gap-2"><strong class="text-2xl text-gold">{{ progress }}%</strong><p class="text-sm text-muted">{{ Math.abs(delta ?? 0).toFixed(1) }} kg {{ (delta ?? 0) <= 0 ? 'lost' : 'gained' }} · {{ remaining?.toFixed(1) }} kg from target</p></div>
        <div role="progressbar" aria-label="Progress toward target weight" :aria-valuenow="progress" class="mt-3 h-2 overflow-hidden rounded-full bg-edge"><div class="h-full rounded-full bg-gold" :style="{ width: `${progress}%` }" /></div>
      </MemberCard>
      <MemberCard title="Weight trend">
        <template #action><button v-if="canLogWeight" type="button" :class="mPrimary" @click="open('weight')">Log weight</button></template>
        <MemberWeightChart :weights="weights" :target="target ?? undefined" :current="current" />
      </MemberCard>
      <div v-if="coach" class="grid items-start gap-5 @4xl:grid-cols-[minmax(0,1fr)_minmax(0,1.45fr)]">
        <MemberCard title="Activity history"><MemberActivityCalendar :member-id="id" :refresh="stamp" /></MemberCard>
        <div class="space-y-5">
          <MemberCard title="Consistency">
            <template #action><span class="text-sm text-muted">14-day snapshot</span></template>
            <dl class="grid grid-cols-2 gap-3 sm:grid-cols-4">
              <div v-for="[label, value] in [['Workouts done', last14?.workoutsPlanned ? `${last14.workoutsDone}/${last14.workoutsPlanned}` : '—'], ['Meals had', pct(last14?.mealPercent)], ['Current streak', String(last14?.currentStreak ?? '—')], ['Last workout', progressData ? lastWorkoutText : '—']]" :key="label"><dt class="text-sm text-muted">{{ label }}</dt><dd class="mt-1 text-base font-bold">{{ value }}</dd></div>
            </dl>
          </MemberCard>
          <MemberCard :title="`${month?.label ?? dateLabel(today, { month: 'long', year: 'numeric' })} at a glance`">
            <dl class="grid grid-cols-2 gap-3 sm:grid-cols-4">
              <div v-for="[label, value] in [['Workouts done', month?.workoutsPlanned ? `${month.workoutsDone}/${month.workoutsPlanned}` : '—'], ['Meals had', month?.mealsPlanned ? `${pct(month.mealPercent)} (${month.mealsHad}/${month.mealsPlanned})` : '—'], ['Best streak', String(month?.bestStreak ?? '—')], ['Days missed', String(month?.daysMissed ?? '—')]]" :key="label"><dt class="text-sm text-muted">{{ label }}</dt><dd class="mt-1 font-bold">{{ value }}</dd></div>
            </dl>
            <template v-if="month?.skippedMeals?.length">
              <h3 class="mt-4 text-sm font-bold">Meals skipped most</h3>
              <ul class="mt-2 space-y-2">
                <li v-for="x in month.skippedMeals" :key="x.slot" class="grid grid-cols-[minmax(6.25rem,1fr)_minmax(0,3fr)_auto] items-center gap-2 text-sm"><span>{{ x.label }}</span><span aria-hidden="true" class="h-1.5 rounded-full bg-edge"><span class="block h-full rounded-full bg-gold" :style="{ width: `${Math.min(100, (x.count / month.skippedMeals[0].count) * 100)}%` }" /></span><span class="text-muted">{{ x.count }}×</span></li>
              </ul>
            </template>
          </MemberCard>
        </div>
      </div>
    </template>

    <!-- Membership -->
    <div v-if="view === 'Membership'" class="grid items-start gap-5 @4xl:grid-cols-[minmax(0,1.45fr)_minmax(0,1fr)]">
      <MemberCard title="Membership & billing">
        <template #action><span class="rounded-full border border-gold/35 bg-gold/10 px-3 py-1 text-sm font-semibold text-gold">{{ m.paidUntil ? ms.text : 'Not set' }}</span></template>
        <template v-if="latestPayment">
          <p class="text-sm text-muted">{{ m.planName || latestPayment.planName || 'Membership' }}</p>
          <p class="mt-1 text-3xl font-extrabold text-gold">{{ money(latestPayment.amountPaise) }}</p>
          <p class="mt-1 text-sm text-muted">Paid through {{ dateLabel(m.paidUntil ?? latestPayment.periodEnd) }}</p>
        </template>
        <template v-else>
          <p class="text-sm text-muted">{{ m.planName ? `${m.planName} plan` : 'No plan selected' }}{{ m.feePlan ? ` · ${money(m.feePlan.pricePaise)} fee` : '' }}</p>
          <p class="mt-1 text-sm text-muted">No payment records are available for this member.</p>
        </template>
        <div class="my-4 flex flex-wrap gap-2">
          <button v-if="can.manageFees() && can.writable()" type="button" :class="mPrimary" @click="open('payment')">Record payment</button>
          <button type="button" :class="mButton" @click="open('paymentReminder')">Payment reminder</button>
        </div>
        <h3 class="border-t border-edge pt-4 text-sm font-bold">Payment history</h3>
        <ul v-if="m.payments.length" class="mt-2 divide-y divide-edge">
          <li v-for="p in m.payments" :key="p.id" class="flex flex-wrap justify-between gap-2 py-2 text-sm"><span class="text-muted">{{ dateLabel(p.paidOn) }} · {{ methodLabel(p.method) }} · through {{ dateLabel(p.periodEnd) }}{{ p.reference ? ` · ${p.reference}` : '' }}</span><strong>{{ money(p.amountPaise) }}</strong></li>
        </ul>
        <p v-else class="mt-2 text-sm text-muted">No transactions to show.</p>
      </MemberCard>
      <MemberCard title="Member access">
        <p class="text-sm leading-relaxed text-muted">{{ m.login.accepted ? 'Has set a password.' : 'Has not set a password yet.' }} App login is <b class="text-ink">{{ m.login.enabled ? 'on' : 'off' }}</b>.</p>
        <p v-if="dialogError && !action" role="alert" class="mt-2 text-sm text-gold">{{ dialogError }}</p>
        <div v-if="canEditProfile" class="mt-4 flex flex-wrap gap-2">
          <button type="button" :class="mButton" :disabled="busy" @click="toggleLogin">{{ m.login.enabled ? 'Switch login off' : 'Switch login on' }}</button>
          <button v-if="!m.login.accepted" type="button" :class="mButton" :disabled="busy" @click="newInvite"><MIcon name="link" :size="16" />New invite link</button>
        </div>
        <div v-if="inviteToken" class="mt-4"><MemberInviteLink :token="inviteToken" /></div>
        <button v-if="canEditProfile" type="button" :class="`${mButton} mt-4`" @click="open('remove')">Remove member</button>
      </MemberCard>
    </div>

    <!-- Dialogs -->
    <RemindDialog v-if="action === 'reminder'" :client="{ id: m.id, name: m.name, phone: m.phone }" @close="closeDialog" @sent="() => { void reload() }" />
    <MemberPaymentReminder v-else-if="action === 'paymentReminder'" :member="m" @close="closeDialog" />
    <Dialog v-else-if="action" :title="dialogTitle[action]" @close="closeDialog">
      <form class="space-y-4" @submit.prevent="submitDialog">
        <template v-if="action === 'profile'">
          <label :class="mLabel">Name<input v-model="profile.name" required maxlength="120" :class="fieldMt" /></label>
          <label :class="mLabel">Phone<input :value="m.phone" disabled :class="fieldMt" /><span class="mt-1 block text-sm font-normal text-muted">The sign-in number cannot be changed here.</span></label>
          <label :class="mLabel">Email<input v-model="profile.email" type="email" maxlength="200" :class="fieldMt" /></label>
          <label :class="mLabel">Trainer<select v-model="profile.trainerId" :class="fieldMt"><option value="">Not assigned</option><option v-for="t in staff" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
          <label :class="mLabel">Diet<select v-model="profile.dietType" :class="fieldMt"><option value="veg">Veg</option><option value="non_veg">Non-veg</option></select></label>
          <label v-if="can.viewFees()" :class="mLabel">Fee plan<select v-model="profile.feePlanId" :class="fieldMt"><option value="">None</option><option v-for="p in feePlans" :key="p.id" :value="p.id">{{ p.name }}</option></select></label>
          <label :class="mLabel">Status<select v-model="profile.status" :class="fieldMt"><option value="active">Active</option><option value="frozen">Frozen (paused)</option></select></label>
          <label :class="mLabel">Notes<textarea v-model="profile.notes" maxlength="2000" rows="2" :class="`${fieldMt} py-2.5`" /></label>
        </template>
        <template v-if="action === 'goal'">
          <label :class="mLabel">Goal<input v-model="goal.goal" maxlength="200" :class="fieldMt" /></label>
          <label v-if="canEditProfile" :class="mLabel">Height (cm)<input v-model.number="goal.heightCm" type="number" min="50" max="260" step="1" :class="fieldMt" /></label>
          <div class="grid gap-2 sm:grid-cols-3">
            <label :class="mLabel">Start (kg)<input v-model.number="goal.start" type="number" min="20" max="400" step=".1" :class="fieldMt" /></label>
            <label :class="mLabel">Ideal (kg)<input v-model.number="goal.ideal" type="number" min="20" max="250" step=".1" :class="fieldMt" /></label>
            <label :class="mLabel">Target (kg)<input v-model.number="goal.target" type="number" min="20" max="250" step=".1" :class="fieldMt" /></label>
          </div>
        </template>
        <template v-if="action === 'weight'">
          <label :class="mLabel">Weight (kg)<input v-model.number="wForm.kg" required type="number" min="20" max="400" step=".1" :class="fieldMt" /></label>
          <label :class="mLabel">Date<input v-model="wForm.onDate" type="date" required :max="today" :class="fieldMt" /></label>
        </template>
        <template v-if="action === 'payment'">
          <p class="text-sm text-muted">Record money you have received from this member. This does not charge them.</p>
          <label v-if="feePlans?.length" :class="mLabel">Plan<select v-model="pay.feePlanId" :class="fieldMt" @change="pickPlan"><option value="">{{ m.feePlan ? 'Keep current plan' : 'No plan' }}</option><option v-for="p in feePlans" :key="p.id" :value="p.id">{{ p.name }} · {{ money(p.pricePaise) }}</option></select></label>
          <label :class="mLabel">Amount (₹)<input v-model.number="pay.amount" required type="number" min="1" max="1000000" step=".01" :class="fieldMt" /></label>
          <div class="grid gap-2 sm:grid-cols-2">
            <label :class="mLabel">Payment date<input v-model="pay.paidOn" type="date" required :max="today" :class="fieldMt" @change="suggestThrough" /></label>
            <label :class="mLabel">Paid through<input v-model="pay.paidThrough" type="date" :class="fieldMt" /></label>
          </div>
          <label :class="mLabel">Method<select v-model="pay.method" :class="fieldMt"><option v-for="x in ['upi', 'cash', 'card', 'bank_transfer', 'cheque', 'other']" :key="x" :value="x">{{ methodLabel(x) }}</option></select></label>
          <label :class="mLabel">Reference<input v-model="pay.reference" maxlength="120" placeholder="UPI ref, receipt no." :class="fieldMt" /></label>
        </template>
        <template v-if="action === 'template'">
          <p class="text-sm text-muted">Fill meals from a saved diet template, starting on {{ dateLabel(day, { weekday: 'long', day: 'numeric', month: 'short' }) }}.</p>
          <label :class="mLabel">Template<select v-model="tpl.templateId" :class="fieldMt"><option v-for="t in library?.dietTemplates" :key="t.id" :value="t.id">{{ t.name }}</option></select></label>
          <label v-if="tplPicked?.weeks" :class="mLabel">Variant<select v-model="tpl.variant" :class="fieldMt"><option value="veg">Vegetarian</option><option value="non_veg">Non-veg</option></select></label>
          <label :class="mLabel">Days to fill<select v-model.number="tpl.days" :class="fieldMt"><option v-for="n in [1, 3, 7]" :key="n" :value="n">{{ n }} day{{ n === 1 ? '' : 's' }}</option></select></label>
          <label class="flex min-h-11 items-center gap-2 text-sm"><input v-model="tpl.overwrite" type="checkbox" class="size-4 accent-gold" />Replace days that already have meals</label>
        </template>
        <template v-if="action === 'copy'">
          <p class="text-sm text-muted">Copy the current meals, workout and note to the selected days. Marks are never removed.</p>
          <div><label v-for="n in 7" :key="n" class="flex min-h-11 items-center gap-2 text-sm"><input v-model="copy.dates" :value="offset(day, n)" type="checkbox" class="size-4 accent-gold" />{{ dateLabel(offset(day, n), { weekday: 'long', day: 'numeric', month: 'short' }) }}</label></div>
          <label class="flex min-h-11 items-center gap-2 text-sm"><input v-model="copy.overwrite" type="checkbox" class="size-4 accent-gold" />Replace days that already have a plan</label>
        </template>
        <p v-if="action === 'remove'" class="text-sm text-muted">Remove {{ m.name }} from your member lists? Their app login is switched off. Their history and reports are kept.</p>
        <p v-if="dialogError" role="alert" class="text-sm text-gold">{{ dialogError }}</p>
        <button type="submit" :class="mPrimary" :disabled="busy">{{ busy ? 'Saving…' : submitText[action] ?? 'Save' }}</button>
      </form>
    </Dialog>
  </div>
</template>
