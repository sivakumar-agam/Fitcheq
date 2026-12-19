<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import Icon from './Icon.vue'
import Skeleton from './Skeleton.vue'
import { api, can, errorText } from '../lib/api'
import { addDays, isoToday, MEAL_SLOTS, shortDay } from '../lib/format'
import { toast } from '../lib/toast'
import { useLoad } from '../lib/useLoad'

const props = defineProps<{ memberId: string }>()
const today = isoToday()
const from = addDays(today, -6)
const to = addDays(today, 13)
const selected = ref(today)
const message = ref('')
const failure = ref('')
const busy = ref(false)
const editable = can.coach() && can.writable()

// Edited in place, so it loads fresh: a background refresh must never replace what is being typed.
const { data, loading, error, reload } = useLoad(() => api(`/members/${props.memberId}/plan`, { query: { from, to } }), { fresh: true })
const { data: library } = useLoad(() => (can.coach() ? api('/library') : Promise.resolve({ workouts: [], dietTemplates: [] })))

const day = computed(() => data.value?.days.find((d: any) => d.date === selected.value))
const meals = reactive<{ description: string; calories: number | ''; proteinG: number | '' }[]>(Array.from({ length: 5 }, () => ({ description: '', calories: '', proteinG: '' })))
const workout = reactive({ title: '', details: '' })

/** Loads the selected day into the form whenever the day or the data changes. */
watch([day], () => {
  for (let i = 0; i < 5; i++) {
    const m = day.value?.meals.find((x: any) => x.slot === i + 1)
    Object.assign(meals[i], { description: m?.description ?? '', calories: m?.calories ?? '', proteinG: m?.proteinG ?? '' })
  }
  Object.assign(workout, { title: day.value?.workout?.title ?? '', details: day.value?.workout?.details ?? '' })
}, { immediate: true })

async function act(work: () => Promise<unknown>, done: string) {
  busy.value = true
  failure.value = ''
  message.value = ''
  try {
    await work()
    if (done) message.value = done
    if (message.value) toast(message.value.replace(/\.$/, ''))
    await reload()
  } catch (e) {
    failure.value = errorText(e)
  } finally {
    busy.value = false
  }
}

const saveMeals = () =>
  act(
    () => api(`/members/${props.memberId}/plan/${selected.value}/meals`, {
      method: 'PUT',
      body: { meals: meals.map((m, i) => ({ slot: i + 1, description: m.description.trim(), calories: m.calories === '' ? undefined : m.calories, proteinG: m.proteinG === '' ? undefined : m.proteinG })).filter((m) => m.description) },
    }),
    'Meals saved.',
  )
const saveWorkout = () =>
  act(() => api(`/members/${props.memberId}/plan/${selected.value}/workout`, { method: 'PUT', body: workout.title.trim() ? { title: workout.title.trim(), details: workout.details } : null }), workout.title.trim() ? 'Workout saved.' : 'Workout cleared.')
const mark = (path: string, status: string | null) => act(() => api(`/members/${props.memberId}/marks/${selected.value}/${path}`, { method: 'PUT', body: { status } }), 'Marked.')

/* Copy this day onto the next days, keeping anything already planned unless told otherwise. */
const copyDays = ref(3)
const overwrite = ref(false)
const copyDay = () =>
  act(async () => {
    const r = await api(`/members/${props.memberId}/plan/copy`, { body: { fromDate: selected.value, toDates: Array.from({ length: copyDays.value }, (_, i) => addDays(selected.value, i + 1)), overwrite: overwrite.value } })
    message.value = `Copied to ${r.copied.length} day${r.copied.length === 1 ? '' : 's'}${r.skipped.length ? `; kept ${r.skipped.length} that already had a plan` : ''}.`
  }, '')
const templateId = ref('')
const templateDays = ref(1)
const applyTemplate = () =>
  act(async () => {
    const r = await api(`/members/${props.memberId}/plan/apply-template`, { body: { templateId: templateId.value, startDate: selected.value, days: templateDays.value, overwrite: overwrite.value } })
    message.value = `Filled ${r.applied.length} day${r.applied.length === 1 ? '' : 's'}${r.skipped.length ? `; kept ${r.skipped.length} that already had meals` : ''}.`
  }, '')
const pickWorkout = (id: string) => {
  const w = library.value?.workouts.find((x: any) => x.id === id)
  if (w) Object.assign(workout, { title: w.name, details: w.details })
}
const canMark = computed(() => editable && selected.value <= today && selected.value >= addDays(today, -7))
const dayTone = (d: any) => (d.workout?.status === 'done' ? 'success' : d.workout?.status === 'skipped' ? 'warning' : d.workout || d.meals.length ? 'info' : '')
const dayStatus = (d: any) => (d.workout ? (d.workout.status === 'done' ? 'Workout done' : d.workout.status === 'skipped' ? 'Skipped' : 'Workout planned') : d.meals.length ? 'Meals only' : 'Empty')
</script>

<template>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="2" />
  <div v-else-if="data" class="stack">
    <div class="strip" role="tablist" aria-label="Days">
      <button v-for="d in data.days" :key="d.date" class="day" :class="{ sel: d.date === selected, today: d.date === today }" role="tab" :aria-selected="d.date === selected" @click="selected = d.date">
        <div class="d">{{ shortDay(d.date) }}</div>
        <div class="s"><span class="dot" :class="dayTone(d)"></span> {{ dayStatus(d) }}</div>
      </button>
    </div>
    <p v-if="failure" class="notice danger" role="alert">{{ failure }}</p>

    <div class="card stack">
      <div class="row between"><h2 class="card-title"><Icon name="utensils" />Meals · {{ shortDay(selected) }}</h2><span class="muted small"><Icon name="lock" :size="13" /> Private to this member</span></div>
      <div v-for="(slot, i) in MEAL_SLOTS" :key="slot" class="slot">
        <span class="name">{{ slot }}</span>
        <input v-model="meals[i].description" class="input" :disabled="!editable" placeholder="What to eat" maxlength="300" :aria-label="`${slot} description`" />
        <input v-model.number="meals[i].calories" class="input" type="number" min="0" :disabled="!editable" placeholder="kcal" :aria-label="`${slot} calories`" />
        <input v-model.number="meals[i].proteinG" class="input" type="number" min="0" :disabled="!editable" placeholder="prot. g" :aria-label="`${slot} protein`" />
        <span class="mark" v-if="day?.meals.find((m: any) => m.slot === i + 1)">
          <button type="button" :class="{ 'on-had': day.meals.find((m: any) => m.slot === i + 1).status === 'had' }" :aria-pressed="day.meals.find((m: any) => m.slot === i + 1).status === 'had'" :disabled="!canMark || busy" title="Mark as had" @click="mark(`meals/${i + 1}`, day.meals.find((m: any) => m.slot === i + 1).status === 'had' ? null : 'had')">Had</button>
          <button type="button" :class="{ 'on-skipped': day.meals.find((m: any) => m.slot === i + 1).status === 'skipped' }" :aria-pressed="day.meals.find((m: any) => m.slot === i + 1).status === 'skipped'" :disabled="!canMark || busy" title="Mark as skipped" @click="mark(`meals/${i + 1}`, day.meals.find((m: any) => m.slot === i + 1).status === 'skipped' ? null : 'skipped')">Skip</button>
        </span>
      </div>
      <div v-if="editable" class="row"><button class="btn primary" type="button" :disabled="busy" @click="saveMeals"><Icon name="check" :size="16" />Save meals</button><span class="muted small">Empty rows are removed from the day.</span></div>
    </div>

    <div class="card stack">
      <div class="row between"><h2 class="card-title"><Icon name="dumbbell" />Workout · {{ shortDay(selected) }}</h2>
        <span v-if="day?.workout" class="mark">
          <button type="button" :class="{ 'on-done': day.workout.status === 'done' }" :aria-pressed="day.workout.status === 'done'" :disabled="!canMark || busy" @click="mark('workout', day.workout.status === 'done' ? null : 'done')">Done</button>
          <button type="button" :class="{ 'on-skipped': day.workout.status === 'skipped' }" :aria-pressed="day.workout.status === 'skipped'" :disabled="!canMark || busy" @click="mark('workout', day.workout.status === 'skipped' ? null : 'skipped')">Skipped</button>
        </span>
      </div>
      <div class="form-grid">
        <label v-if="editable && library?.workouts.length" class="field"><span>From your library</span>
          <select class="input" @change="pickWorkout(($event.target as HTMLSelectElement).value)"><option value="">Choose…</option><option v-for="w in library.workouts" :key="w.id" :value="w.id">{{ w.name }}</option></select>
        </label>
        <label class="field"><span>Title</span><input v-model="workout.title" class="input" :disabled="!editable" maxlength="120" placeholder="Push day, Rest day…" /></label>
        <label class="field wide"><span>Details</span><textarea v-model="workout.details" class="input" :disabled="!editable" maxlength="4000" placeholder="Exercises, sets and reps"></textarea></label>
      </div>
      <div v-if="editable" class="row"><button class="btn primary" type="button" :disabled="busy" @click="saveWorkout">{{ workout.title.trim() ? 'Save workout' : 'Clear workout' }}</button></div>
      <p class="muted small">A workout marked done counts as the member coming to the gym that day.</p>
    </div>

    <div v-if="editable" class="card stack">
      <h2 class="card-title"><Icon name="sparkle" />Save time</h2>
      <div class="row">
        <button class="btn" type="button" :disabled="busy" @click="copyDay"><Icon name="copy" :size="16" />Copy {{ shortDay(selected) }} to the next</button>
        <select v-model.number="copyDays" class="input" style="width: 90px" aria-label="Days to copy to"><option v-for="n in [1, 2, 3, 5, 7]" :key="n" :value="n">{{ n }} day{{ n === 1 ? '' : 's' }}</option></select>
      </div>
      <div v-if="library?.dietTemplates.length" class="row">
        <select v-model="templateId" class="input" style="width: 240px; max-width: 100%" aria-label="Diet template"><option value="">Fill meals from a template…</option><option v-for="t in library.dietTemplates" :key="t.id" :value="t.id">{{ t.name }} ({{ t.dietType === 'veg' ? 'veg' : 'non-veg' }})</option></select>
        <select v-model.number="templateDays" class="input" style="width: 90px" aria-label="Days to fill"><option v-for="n in [1, 3, 7]" :key="n" :value="n">{{ n }} day{{ n === 1 ? '' : 's' }}</option></select>
        <button class="btn" :disabled="busy || !templateId" @click="applyTemplate">Fill meals</button>
      </div>
      <label class="check"><input v-model="overwrite" type="checkbox" /><span>Replace days that already have a plan<br /><span class="muted small">Off by default: planned days are kept. Marks are never removed.</span></span></label>
    </div>
  </div>
</template>
