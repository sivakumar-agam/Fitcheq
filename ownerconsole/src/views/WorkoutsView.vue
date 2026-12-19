<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import Glyph from '../figma/diet-glyph.vue'
import { notify } from '../figma/notice'
import { fromApi, goals, groupGoal, removeWeek, removeWorkout, saveWeek, saveWorkout, weekdays, type Exercise, type Week, type Workout } from '../figma/workout-model'
import { api, can, errorText } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const panel = 'min-w-0 rounded-2xl border border-edge bg-panel shadow-business-card'
const button = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-xl border border-edge bg-canvas px-3 text-sm font-semibold text-ink hover:border-gold/45 hover:bg-gold/5'
const primary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-bold text-[#151105] shadow-[0_4px_20px_#d5a51f30] hover:bg-[#f3d67a]'
const field = 'block min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-3 text-sm text-ink placeholder:text-muted'

type Editor = { kind: 'workout'; item?: Workout } | { kind: 'week'; item?: Week } | { kind: 'deleteWorkout'; item: Workout } | { kind: 'deleteWeek'; item: Week }
const { data, loading, error, reload } = useLoad(async () => { const [lib, weeks] = await Promise.all([api('/library'), api<any[]>('/library/workout-weeks')]); return fromApi(lib, weeks) }, { fresh: true })
const editable = () => can.coach() && can.writable()
const library = computed(() => data.value ?? { workouts: [], weeks: [] })
const view = ref<'Library' | 'Week templates'>('Library')
const query = ref('')
const goal = ref('')
const selected = ref<string>()
const editor = ref<Editor | null>(null)
const busy = ref(false)
const formError = ref('')
const detail = ref<HTMLElement>()

const filtered = computed(() => library.value.workouts.filter((w) => (!goal.value || groupGoal(w.goal) === goal.value) && [w.name, ...w.exercises.map(([n]) => n)].some((v) => v.toLowerCase().includes(query.value.trim().toLowerCase()))))
const active = computed(() => filtered.value.find((w) => w.id === selected.value) ?? filtered.value[0])
const placed = computed(() => { const e = editor.value; return e?.kind === "deleteWorkout" ? library.value.weeks.reduce((sum, w) => sum + w.days.filter((id) => id === e.item.id).length, 0) : 0 })
const title = computed(() => { const e = editor.value; return !e ? '' : e.kind === 'workout' ? (e.item ? 'Edit workout' : 'New workout') : e.kind === 'week' ? (e.item ? 'Edit week template' : 'New week template') : e.kind === 'deleteWorkout' ? 'Delete workout?' : 'Delete week template?' })

const wf = reactive({ name: '', goal: goals[0], minutes: '45', exercises: [['', '']] as Exercise[] })
const weekForm = reactive({ name: '', days: weekdays.map(() => '') })

function open(next: Editor) {
  formError.value = ''
  if (next.kind === 'workout') Object.assign(wf, { name: next.item?.name ?? '', goal: next.item?.goal ?? goals[0], minutes: String(next.item?.minutes ?? 45), exercises: next.item ? next.item.exercises.map((e): Exercise => [...e]) : [['', '']] })
  if (next.kind === 'week') Object.assign(weekForm, { name: next.item?.name ?? '', days: weekdays.map((_, i) => next.item?.days[i] ?? '') })
  editor.value = next
}
async function attempt(action: () => Promise<unknown>, message: string): Promise<boolean> {
  busy.value = true
  formError.value = ''
  try {
    await action()
    await reload()
    editor.value = null
    notify(message)
    return true
  } catch (e) {
    formError.value = errorText(e)
    return false
  } finally {
    busy.value = false
  }
}
async function submitWorkout() {
  const e = editor.value
  if (e?.kind !== 'workout') return
  const title = wf.name.trim()
  const cleaned = wf.exercises.map(([n, p]): Exercise => [n.trim(), p.trim()])
  if (!title || cleaned.some(([n, p]) => !n || !p)) { formError.value = 'Give the workout a name, and fill in a name and sets or time for every exercise.'; return }
  const item: Workout = { id: e.item?.id ?? '', name: title, goal: wf.goal, minutes: Number(wf.minutes), exercises: cleaned }
  if (await attempt(() => saveWorkout(item, Boolean(e.item)), 'Workout saved. Trainers can use it in member plans.')) {
    query.value = ''
    goal.value = ''
    view.value = 'Library'
    selected.value = library.value.workouts.find((w) => w.name === title)?.id ?? selected.value
  }
}
async function submitWeek() {
  const e = editor.value
  if (e?.kind !== 'week') return
  const name = weekForm.name.trim()
  if (!name) return
  await attempt(() => saveWeek({ id: e.item?.id ?? '', name, days: [...weekForm.days] }, Boolean(e.item)), 'Week template saved.')
}
async function confirmRemove() {
  const e = editor.value
  if (e?.kind === 'deleteWorkout') await attempt(() => removeWorkout(e.item.id), 'Workout deleted. Plans already given to members are not changed.')
  else if (e?.kind === 'deleteWeek') await attempt(() => removeWeek(e.item.id), 'Week template deleted.')
}
function choose(id: string, event: MouseEvent) {
  selected.value = id
  const d = detail.value
  if (d && d.getBoundingClientRect().top > (event.currentTarget as HTMLElement).getBoundingClientRect().bottom) d.focus()
}
function setExercise(index: number, key: 0 | 1, value: string) {
  wf.exercises = wf.exercises.map((row, i): Exercise => (i !== index ? row : key === 0 ? [value, row[1]] : [row[0], value]))
}
</script>

<template>
  <div class="@container space-y-5 pb-5">
    <header class="relative isolate flex flex-wrap items-center justify-between gap-4 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#302718] via-[#222019] to-panel p-5 shadow-business-header sm:p-6">
      <svg viewBox="0 0 260 160" aria-hidden="true" class="pointer-events-none absolute right-[10%] -bottom-16 -z-10 hidden w-85 text-gold/20 @3xl:block" fill="none" stroke="currentColor" stroke-width="1.25"><circle cx="134" cy="86" r="68" stroke-dasharray="3 7" /><circle cx="134" cy="86" r="54" /><g transform="rotate(-25 134 86)"><rect x="91" y="53" width="19" height="66" rx="5" /><rect x="158" y="53" width="19" height="66" rx="5" /><path d="M91 68H79v36h12m86-36h12v36h-12m-67-23h48m-48 10h48" /></g></svg>
      <div><p class="flex items-center gap-2 text-sm font-semibold text-gold"><Glyph name="weight" />Training programs</p><h1 class="mt-2 text-3xl font-extrabold tracking-tight sm:text-4xl">Workouts</h1><p class="mt-2 text-sm text-muted">Browse reusable sessions and organize them into weekly plans.</p></div>
      <button v-if="editable()" type="button" :class="primary" @click="open({ kind: view === 'Library' ? 'workout' : 'week' })"><Glyph name="plus" />{{ view === 'Library' ? 'New workout' : 'New week template' }}</button>
    </header>

    <div class="flex flex-wrap items-center justify-between gap-3">
      <div role="group" aria-label="Workout workspace" class="inline-flex flex-wrap gap-1 rounded-xl border border-edge bg-panel p-1"><button v-for="option in (['Library', 'Week templates'] as const)" :key="option" type="button" :aria-pressed="option === view" :class="`inline-flex min-h-11 items-center gap-2 rounded-lg px-3 text-sm font-semibold ${option === view ? 'bg-gold text-[#151105]' : 'text-muted hover:text-ink'}`" @click="view = option"><Glyph :name="option === 'Library' ? 'weight' : 'calendar'" />{{ option }}</button></div>
      <span class="text-sm text-muted">Shared with your trainers</span>
    </div>

    <p v-if="error" role="alert" class="rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ error }}</p>
    <div v-else-if="loading" class="grid items-start gap-5 @3xl:grid-cols-[minmax(0,1fr)_minmax(0,1.55fr)]" aria-busy="true"><div class="h-72 animate-pulse rounded-2xl bg-white/5" /><div class="h-96 animate-pulse rounded-2xl bg-white/5" /></div>

    <div v-else-if="view === 'Library'" class="grid items-start gap-5 @3xl:grid-cols-[minmax(0,1fr)_minmax(0,1.55fr)]">
      <section :class="panel" aria-labelledby="workout-library-heading">
        <div class="space-y-3 border-b border-edge p-4 sm:p-5">
          <div class="flex flex-wrap items-baseline justify-between gap-2"><h2 id="workout-library-heading" class="font-bold">Workout library</h2><p role="status" class="text-sm text-muted">{{ filtered.length }} of {{ library.workouts.length }} workouts</p></div>
          <label class="relative block"><span class="sr-only">Search workouts or exercises</span><span class="pointer-events-none absolute inset-y-0 left-3 flex items-center text-muted"><Glyph name="search" /></span><input v-model="query" type="search" :class="`${field} pl-9`" placeholder="Search workouts or exercises" /></label>
          <label class="block"><span class="sr-only">Filter by workout focus</span><select v-model="goal" :class="field"><option value="">All training focuses</option><option v-for="value in goals" :key="value">{{ value }}</option></select></label>
        </div>
        <ul v-if="filtered.length" class="max-h-72 space-y-1 overflow-y-auto p-2 @3xl:max-h-none"><li v-for="workout in filtered" :key="workout.id"><button type="button" :aria-pressed="active?.id === workout.id" :class="`flex min-h-13 w-full items-center gap-2.5 rounded-xl border px-3 py-2 text-left ${active?.id === workout.id ? 'border-gold/35 bg-gold/10' : 'border-transparent hover:bg-canvas'}`" @click="choose(workout.id, $event)">
          <span :class="`grid size-8 shrink-0 place-items-center rounded-lg bg-canvas ${active?.id === workout.id ? 'text-gold' : 'text-muted'}`"><Glyph name="weight" /></span><span class="min-w-0 flex-1"><span class="block text-sm font-bold wrap-break-word">{{ workout.name }}</span><span class="mt-0.5 block text-sm text-muted">{{ workout.goal }} · {{ workout.minutes }} min</span></span><span :class="active?.id === workout.id ? 'text-gold' : 'text-muted'"><Glyph name="arrow" /></span>
        </button></li></ul>
        <div v-else class="space-y-3 p-5"><p class="text-sm text-muted">{{ library.workouts.length ? 'No workouts match your filters.' : 'Your workout library is empty.' }}</p><button v-if="library.workouts.length" :class="button" type="button" @click="goal = ''; query = ''">Clear filters</button><button v-else-if="editable()" :class="button" type="button" @click="open({ kind: 'workout' })"><Glyph name="plus" />New workout</button></div>
      </section>
      <section ref="detail" tabindex="-1" aria-labelledby="workout-preview-heading" :class="`${panel} overflow-hidden focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-gold`">
        <template v-if="active">
          <header class="space-y-4 border-b border-edge bg-linear-to-br from-[#29251c] to-panel p-4 sm:p-5">
            <div class="flex flex-wrap items-center justify-between gap-2"><span class="rounded-full border border-gold/35 bg-gold/10 px-2.5 py-1 text-xs font-bold text-gold">{{ active.goal }}</span><span class="text-sm font-semibold text-muted">Workout preview</span></div>
            <h2 id="workout-preview-heading" class="text-2xl font-extrabold wrap-break-word sm:text-3xl">{{ active.name }}</h2>
            <div class="flex flex-wrap gap-x-5 gap-y-2 text-sm text-muted"><span class="inline-flex items-center gap-2"><Glyph name="clock" />{{ active.minutes }} min</span><span class="inline-flex items-center gap-2"><Glyph name="list" />{{ active.exercises.length }} {{ active.exercises.length === 1 ? 'exercise' : 'exercises' }}</span></div>
          </header>
          <div class="px-4 sm:px-5"><div class="flex flex-wrap items-baseline justify-between gap-2 border-b border-edge py-3"><h3 class="font-bold">Exercise sequence</h3><span class="text-sm text-muted">Sets, reps or time</span></div>
            <ol class="divide-y divide-edge"><li v-for="([name, prescription], index) in active.exercises" :key="index" class="grid grid-cols-[auto_minmax(0,1fr)_minmax(4rem,.6fr)] items-center gap-2 py-3 sm:gap-3"><span class="grid size-8 place-items-center rounded-lg border border-edge bg-canvas text-sm font-semibold text-muted tabular-nums" aria-hidden="true">{{ String(index + 1).padStart(2, '0') }}</span><span class="text-sm font-semibold wrap-break-word">{{ name }}</span><span class="text-right text-sm wrap-break-word text-gold tabular-nums">{{ prescription }}</span></li></ol>
          </div>
          <footer v-if="editable()" class="flex flex-wrap gap-2 border-t border-edge p-4 sm:px-5"><button :class="button" type="button" @click="open({ kind: 'workout', item: active })"><Glyph name="edit" />Edit workout</button><button :class="button" type="button" @click="open({ kind: 'deleteWorkout', item: active })">Delete workout</button></footer>
        </template>
        <div v-else class="p-5"><h2 id="workout-preview-heading" class="font-bold">Workout preview</h2><p class="mt-2 text-sm text-muted">A workout will appear here when there’s a match in the library.</p></div>
      </section>
    </div>

    <section v-else aria-labelledby="workout-weeks-heading" class="space-y-3">
      <h2 id="workout-weeks-heading" class="text-lg font-bold">Week templates</h2>
      <div v-if="library.weeks.length" class="grid gap-4 @3xl:grid-cols-2 @6xl:grid-cols-3"><article v-for="week in library.weeks" :key="week.id" :class="`${panel} p-4 sm:p-5`">
        <h3 class="text-lg font-bold wrap-break-word">{{ week.name }}</h3><p class="mt-1 text-sm text-muted">{{ week.days.filter(Boolean).length }} of 7 days scheduled</p>
        <dl class="my-3 divide-y divide-edge border-y border-edge"><div v-for="(day, index) in weekdays" :key="day" class="grid grid-cols-[minmax(5.75rem,.7fr)_minmax(0,1fr)] gap-2 py-2 text-sm"><dt class="font-semibold">{{ day }}</dt><dd class="text-right wrap-break-word text-muted">{{ library.workouts.find((item) => item.id === week.days[index])?.name ?? 'Rest / no workout' }}</dd></div></dl>
        <div v-if="editable()" class="flex flex-wrap gap-2"><button type="button" :class="button" @click="open({ kind: 'week', item: week })"><Glyph name="edit" />Edit</button><button type="button" :class="button" @click="open({ kind: 'deleteWeek', item: week })">Delete</button></div>
      </article></div>
      <div v-else :class="`${panel} p-6 sm:p-8`"><span class="grid size-10 place-items-center rounded-xl border border-gold/35 bg-gold/10 text-gold"><Glyph name="calendar" /></span><h3 class="mt-4 text-lg font-bold">No week templates yet</h3><p class="mt-1 text-sm text-muted">Create a reusable week by choosing a library workout or a rest day for each day.</p></div>
    </section>

    <Dialog v-if="editor" :title="title" :wide="editor.kind === 'workout'" @close="editor = null">
      <form v-if="editor.kind === 'workout'" class="space-y-4" @submit.prevent="submitWorkout">
        <label class="block text-sm font-semibold">Workout name<input v-model="wf.name" :class="`${field} mt-1.5`" required pattern=".*\S.*" maxlength="100" placeholder="e.g. Legs day" /></label>
        <div class="grid grid-cols-2 gap-3">
          <label class="text-sm font-semibold">Focus<select v-model="wf.goal" :class="`${field} mt-1.5`"><option v-if="!goals.includes(wf.goal)">{{ wf.goal }}</option><option v-for="value in goals" :key="value">{{ value }}</option></select></label>
          <label class="text-sm font-semibold">Duration (min)<input v-model="wf.minutes" type="number" min="1" max="999" step="1" required :class="`${field} mt-1.5`" /></label>
        </div>
        <fieldset class="space-y-2"><legend class="mb-2 text-sm font-bold">Exercises</legend>
          <div v-for="([name, prescription], index) in wf.exercises" :key="index" class="grid grid-cols-[minmax(0,1.25fr)_minmax(0,1fr)_auto] items-end gap-2">
            <label class="min-w-0 text-sm text-muted"><span class="sr-only">Exercise {{ index + 1 }} </span>Name<input required pattern=".*\S.*" maxlength="100" :class="`${field} mt-1`" :value="name" placeholder="e.g. Squat" @input="setExercise(index, 0, ($event.target as HTMLInputElement).value)" /></label>
            <label class="min-w-0 text-sm text-muted"><span class="sr-only">Exercise {{ index + 1 }} </span>Sets / time<input required pattern=".*\S.*" maxlength="100" :class="`${field} mt-1`" :value="prescription" placeholder="e.g. 3 × 10" @input="setExercise(index, 1, ($event.target as HTMLInputElement).value)" /></label>
            <button :class="`${button} size-11 px-0 disabled:text-muted disabled:hover:border-edge`" type="button" :aria-label="`Remove exercise ${index + 1}`" :disabled="wf.exercises.length === 1" @click="wf.exercises = wf.exercises.filter((_, i) => i !== index)"><Glyph name="close" /></button>
          </div>
        </fieldset>
        <p v-if="formError" role="alert" class="rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="button" :class="button" @click="wf.exercises = [...wf.exercises, ['', '']]"><Glyph name="plus" />Add exercise</button><button :class="primary" type="submit" :disabled="busy"><Glyph name="check" />{{ busy ? 'Saving…' : 'Save workout' }}</button></div>
      </form>
      <form v-else-if="editor.kind === 'week'" class="space-y-4" @submit.prevent="submitWeek">
        <label class="block text-sm font-semibold">Template name<input v-model="weekForm.name" required pattern=".*\S.*" maxlength="100" :class="`${field} mt-1.5`" /></label>
        <label v-for="(day, index) in weekdays" :key="day" class="grid items-center gap-1.5 text-sm font-semibold sm:grid-cols-[100px_minmax(0,1fr)]">{{ day }}<select v-model="weekForm.days[index]" :class="field"><option value="">Rest / no workout</option><option v-for="workout in library.workouts" :key="workout.id" :value="workout.id">{{ workout.name }}</option></select></label>
        <p v-if="formError" role="alert" class="rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ formError }}</p>
        <button :class="primary" type="submit" :disabled="busy"><Glyph name="check" />{{ busy ? 'Saving…' : 'Save week template' }}</button>
      </form>
      <div v-else class="space-y-4"><p class="text-sm wrap-break-word text-muted">Remove “{{ editor.item.name }}” from your library?<template v-if="placed > 0"> This also clears {{ placed }} scheduled {{ placed === 1 ? 'day' : 'days' }} in week templates.</template></p>
        <p v-if="formError" role="alert" class="rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="button" :class="button" @click="editor = null">Cancel</button><button type="button" :class="primary" :disabled="busy" @click="confirmRemove">Confirm delete</button></div></div>
    </Dialog>
  </div>
</template>
