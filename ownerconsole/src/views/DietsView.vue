<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import Dialog from '../figma/Dialog.vue'
import Glyph from '../figma/diet-glyph.vue'
import { blankTemplate, copyWeeks, days, fromApi, filled, numberFormat, numeric, remove as removeTemplate, save as saveTemplate, slots, variants, type DietTemplate, type Meal, type Variant } from '../figma/diet-model'
import { notify } from '../figma/notice'
import { api, can, errorText } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const button = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-xl border border-edge bg-canvas px-3 text-sm font-semibold hover:border-gold/45 hover:bg-gold/5'
const primary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-bold text-[#151105] hover:bg-[#f3d67a] shadow-[0_4px_20px_#d5a51f30]'
const field = 'block min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-3 text-sm text-ink placeholder:text-muted'
const panel = 'min-w-0 rounded-2xl border border-edge bg-panel shadow-business-card'

const { data, loading, error, reload } = useLoad(async () => fromApi(await api<any[]>('/library/diet-plans')), { fresh: true })
const editable = () => can.coach() && can.writable()
const templates = computed<DietTemplate[]>(() => data.value ?? [])

const selected = ref('')
const drafts = ref<Record<string, DietTemplate>>({})
const variant = ref<Variant>('Vegetarian')
const day = ref(0)
const action = ref<'copy' | 'paste' | 'delete' | 'variant' | null>(null)
const dialogError = ref('')
const message = ref('')
const saving = ref(false)
const sheet = ref('')

const library = computed(() => [...templates.value.map((t) => drafts.value[t.id] ?? t), ...Object.values(drafts.value).filter((t) => !templates.value.some((s) => s.id === t.id))])
const current = computed(() => library.value.find((t) => t.id === selected.value) ?? (selected.value ? undefined : library.value[0]))
const other = computed<Variant>(() => (variant.value === 'Vegetarian' ? 'Non-veg' : 'Vegetarian'))
const week = computed(() => current.value?.weeks[variant.value])
const meals = computed(() => week.value?.[day.value] ?? [])
const tally = computed(() => meals.value.filter(filled).length)
const total = (key: 'kcal' | 'protein') => (meals.value.some((m) => m[key] !== '') ? numberFormat.format(meals.value.reduce((sum, m) => sum + Number(m[key]), 0)) : '—')
const dirty = computed(() => Boolean(current.value && drafts.value[current.value.id]))
const isSaved = (id: string) => templates.value.some((t) => t.id === id)

function edit(template: DietTemplate) {
  drafts.value = { ...drafts.value, [template.id]: template }
  message.value = ''
}
function clearDraft(id: string) {
  const next = { ...drafts.value }
  delete next[id]
  drafts.value = next
}
function openAction(next: NonNullable<typeof action.value>) {
  dialogError.value = ''
  sheet.value = ''
  action.value = next
}
function create(source?: DietTemplate) {
  const id = `draft-${crypto.randomUUID()}`
  const template = blankTemplate(id, source ? `${source.name || 'Untitled template'} (copy)` : 'Untitled template')
  if (source) template.weeks = copyWeeks(source.weeks)
  edit(template)
  selected.value = id
  day.value = 0
  variant.value = 'Vegetarian'
  action.value = null
  message.value = source ? 'Template copied into a new draft.' : 'New template draft created.'
}
// Open a template on the variant that actually has meals (a non-veg-only template starts on Non-veg).
watch(() => current.value?.id, (id) => {
  const t = current.value
  if (id && t && !drafts.value[id] && !t.weeks[variant.value].some((d) => d.some(filled)) && t.weeks[other.value].some((d) => d.some(filled))) variant.value = other.value
}, { flush: 'sync' })
function pick(id: string) {
  selected.value = id
  day.value = 0
  message.value = ''
}
function updateMeal(index: number, key: keyof Meal, value: string) {
  const t = current.value
  if (!t || !week.value) return
  const next = week.value.map((row, d) => (d !== day.value ? row : row.map((m, i) => (i === index ? { ...m, [key]: value } : m))))
  edit({ ...t, weeks: { ...t.weeks, [variant.value]: next } })
}
function rename(name: string) {
  if (current.value) edit({ ...current.value, name })
}

async function save() {
  const t = current.value
  if (!t || !t.name.trim() || saving.value) return
  for (const option of variants) {
    const invalidDay = t.weeks[option].findIndex((row) => row.some((m) => !numeric(m.kcal) || !numeric(m.protein)))
    if (invalidDay !== -1) {
      variant.value = option
      day.value = invalidDay
      message.value = `Check the nutrition values for ${days[invalidDay]} in ${option}. Enter a number between 0 and 99,999 with up to two decimal places.`
      return
    }
  }
  saving.value = true
  try {
    const id = await saveTemplate({ ...t, name: t.name.trim() })
    clearDraft(t.id)
    await reload()
    selected.value = id
    message.value = ''
    notify('Diet template saved. Trainers can now use it in member plans.')
  } catch (e) {
    message.value = errorText(e)
  } finally {
    saving.value = false
  }
}

function importSheet() {
  const t = current.value
  if (!t || !week.value) return
  const lines = sheet.value.split(/\r?\n/).filter((l) => l.trim())
  const imported = week.value.map((row) => [...row])
  const cells = new Set<string>()
  if (lines[0]?.split('\t')[0].trim().toLowerCase() === 'day') lines.shift()
  for (const [index, line] of lines.entries()) {
    const parts = line.split('\t')
    const [weekday = '', label = '', description = '', kcal = '', protein = ''] = parts.map((c) => c.trim())
    const d = days.findIndex((n) => [n.toLowerCase(), n.slice(0, 3).toLowerCase()].includes(weekday.toLowerCase()))
    const m = slots.findIndex(([n]) => n.toLowerCase() === label.toLowerCase())
    if (parts.length < 3 || parts.length > 5 || d < 0 || m < 0 || !description || !numeric(kcal) || !numeric(protein) || cells.has(`${d}:${m}`)) {
      dialogError.value = `Data row ${index + 1} is invalid. Check the day, meal name, nutrition values, and duplicate entries.`
      return
    }
    cells.add(`${d}:${m}`)
    imported[d][m] = { description, kcal, protein }
  }
  if (!cells.size) { dialogError.value = 'Paste at least one meal row.'; return }
  edit({ ...t, weeks: { ...t.weeks, [variant.value]: imported } })
  message.value = `${cells.size} ${cells.size === 1 ? 'meal imported' : 'meals imported'} into ${variant.value}. Save to keep your changes.`
  action.value = null
}
function copyVariant() {
  const t = current.value
  if (!t) return
  edit({ ...t, weeks: { ...t.weeks, [variant.value]: copyWeeks(t.weeks)[other.value] } })
  message.value = `Copied the ${other.value} week into ${variant.value}.`
  action.value = null
}
async function confirmDelete() {
  const t = current.value
  if (!t) return
  try {
    if (isSaved(t.id)) await removeTemplate(templates.value.find((x) => x.id === t.id)!)
    clearDraft(t.id)
    await reload()
    selected.value = ''
    message.value = ''
    action.value = null
    notify('Diet template deleted. Plans already given to members are not changed.')
  } catch (e) {
    dialogError.value = errorText(e)
  }
}
const titles = computed(() => ({ copy: 'Copy from template', paste: 'Paste from sheet', delete: 'Delete template?', variant: `Copy from ${other.value}?` }))
</script>

<template>
  <form id="diet-editor" class="@container space-y-5 pb-4" @submit.prevent="save">
    <header class="relative isolate flex flex-wrap items-center justify-between gap-4 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#302717] via-[#231f18] to-panel p-5 shadow-business-header sm:p-6">
      <svg aria-hidden="true" viewBox="0 0 260 160" class="pointer-events-none absolute -right-4 -bottom-12 -z-10 hidden w-80 text-gold/15 sm:block" fill="none" stroke="currentColor"><circle cx="154" cy="101" r="88" /><circle cx="154" cy="101" r="71" /><circle cx="154" cy="101" r="51" /><path d="M102 30 208 171M65 101h177M154 14v150" stroke-dasharray="3 7" /></svg>
      <div><p class="flex items-center gap-2 text-sm font-semibold text-gold"><Glyph name="diet" />Nutrition planning</p><h1 class="mt-2 text-3xl font-extrabold tracking-tight sm:text-4xl">Diet templates</h1><p class="mt-2 text-sm text-muted">Build reusable meal plans, one day at a time.</p></div>
      <button v-if="current && editable()" type="submit" :class="primary" :disabled="saving"><Glyph name="save" />{{ saving ? 'Saving…' : 'Save template' }}</button>
    </header>

    <p v-if="error" role="alert" class="rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold">{{ error }}</p>
    <div v-else-if="loading" class="grid items-start gap-5 @4xl:grid-cols-[250px_minmax(0,1fr)] @6xl:grid-cols-[280px_minmax(0,1fr)]" aria-busy="true">
      <div class="h-64 animate-pulse rounded-2xl bg-white/5" /><div class="h-[32rem] animate-pulse rounded-2xl bg-white/5" />
    </div>
    <div v-else class="grid items-start gap-5 @4xl:grid-cols-[250px_minmax(0,1fr)] @6xl:grid-cols-[280px_minmax(0,1fr)]">
      <aside class="space-y-4">
        <section :class="`${panel} space-y-4 p-4`" aria-labelledby="diet-library">
          <div class="flex items-center justify-between gap-2"><h2 id="diet-library" class="font-bold">Template library</h2><span class="rounded-full border border-edge bg-canvas px-2 py-1 text-xs font-semibold text-muted">{{ library.length }}</span></div>
          <div class="grid gap-2">
            <button v-for="template in library" :key="template.id" type="button" :aria-pressed="template.id === current?.id" :class="`flex min-h-11 items-center gap-2.5 rounded-xl border px-3 py-2 text-left text-sm font-semibold ${template.id === current?.id ? 'border-gold/40 bg-gold/10 text-gold' : 'border-edge bg-canvas text-ink hover:border-gold/40'}`" @click="pick(template.id)"><Glyph name="sheet" /><span class="min-w-0 flex-1 wrap-break-word">{{ template.name || 'Untitled template' }}</span><span v-if="drafts[template.id]" class="shrink-0 text-xs">Draft</span><Glyph name="arrow" /></button>
          </div>
          <button v-if="editable()" type="button" :class="`${button} w-full`" @click="create()"><Glyph name="plus" />New template</button>
          <button v-if="library.length && editable()" type="button" :class="`${button} w-full`" @click="openAction('copy')"><Glyph name="copy" />Copy from template</button>
        </section>
        <section v-if="current" :class="`${panel} space-y-3 p-4`">
          <h2 class="font-bold">Template settings</h2>
          <label class="block text-sm font-semibold">Template name<input :class="`${field} mt-2`" required pattern=".*\S.*" maxlength="100" :value="current.name" :disabled="!editable()" @input="rename(($event.target as HTMLInputElement).value)" /></label>
          <button v-if="editable()" type="button" :class="button" @click="openAction('delete')">Delete template</button>
          <p class="text-sm leading-relaxed text-muted">Templates are starting points, not personalized meal plans. Saved templates are available to your trainers when they plan a member's week.</p>
        </section>
      </aside>

      <section v-if="current && week" :class="`${panel} overflow-hidden`" aria-labelledby="diet-plan-title">
        <div class="flex flex-wrap items-center justify-between gap-3 border-b border-edge p-4 sm:p-5">
          <div><h2 id="diet-plan-title" class="text-xl font-bold">Weekly meal plan</h2><p class="mt-1 text-sm text-muted">{{ dirty ? 'Unsaved changes' : 'Template saved' }}</p></div>
          <button v-if="editable()" type="button" :class="button" @click="openAction('paste')"><Glyph name="sheet" />Paste from sheet</button>
        </div>
        <div class="space-y-4 bg-[#18181a] p-4 sm:p-5">
          <div class="flex flex-wrap items-center justify-between gap-2">
            <div role="group" aria-label="Diet variant" class="flex flex-wrap gap-1 rounded-xl border border-edge bg-canvas p-1"><button v-for="option in variants" :key="option" type="button" :aria-pressed="variant === option" :class="`min-h-11 rounded-lg px-3 text-sm font-semibold ${variant === option ? 'bg-gold text-[#151105]' : 'text-muted hover:text-ink'}`" @click="variant = option; message = ''">{{ option }}</button></div>
            <button v-if="editable()" type="button" :class="button" @click="openAction('variant')"><Glyph name="copy" />Copy from {{ other }}</button>
          </div>
          <div role="group" aria-label="Day of week" class="grid grid-cols-2 gap-1.5 min-[380px]:grid-cols-4 @4xl:grid-cols-7"><button v-for="(name, index) in days" :key="name" type="button" :aria-pressed="index === day" :aria-label="`${name}, ${week[index].filter(filled).length} of 5 meals entered`" :class="`flex min-h-11 min-w-0 flex-col items-center justify-center gap-0.5 rounded-xl border p-1.5 text-sm font-semibold ${index === day ? 'border-gold/45 bg-gold/10 text-gold' : 'border-edge bg-panel text-muted hover:text-ink'}`" @click="day = index"><span>{{ name.slice(0, 3) }}</span><span class="text-xs tabular-nums">{{ week[index].filter(filled).length }}/5</span></button></div>
          <p role="status" :class="message ? 'rounded-lg border border-gold/30 bg-gold/10 px-3 py-2 text-sm text-gold' : 'sr-only'">{{ message }}</p>
        </div>
        <div class="flex flex-wrap items-center justify-between gap-3 border-y border-edge px-4 py-3 sm:px-5">
          <div><h3 class="text-lg font-bold">{{ days[day] }}</h3><p class="text-sm text-muted">{{ tally }} of 5 meals entered</p></div>
          <dl class="flex gap-5 text-sm"><div><dt class="text-muted">Calories entered</dt><dd class="font-bold text-gold tabular-nums">{{ total('kcal') }}<template v-if="total('kcal') !== '—'"> kcal</template></dd></div><div><dt class="text-muted">Protein entered</dt><dd class="font-bold tabular-nums">{{ total('protein') }}<template v-if="total('protein') !== '—'"> g</template></dd></div></dl>
        </div>
        <div class="divide-y divide-edge px-4 sm:px-5">
          <div v-for="([label, time], index) in slots" :key="label" class="grid gap-3 py-4 @3xl:grid-cols-[minmax(7.5rem,.8fr)_minmax(0,2.5fr)_minmax(5rem,.65fr)_minmax(5rem,.65fr)] @3xl:items-start">
            <div class="pt-0.5"><h4 class="text-sm font-bold">{{ label }}</h4><p class="mt-1 flex items-center gap-1.5 text-sm text-muted"><Glyph name="clock" /><time>{{ time }}</time></p></div>
            <label class="min-w-0 text-sm text-muted"><span class="sr-only">{{ label }} description</span><textarea :class="`${field} resize-y py-2.5`" rows="1" placeholder="Add a meal description" :value="meals[index].description" :disabled="!editable()" @input="updateMeal(index, 'description', ($event.target as HTMLTextAreaElement).value)" /></label>
            <div class="grid grid-cols-2 gap-2 @3xl:contents">
              <label v-for="[key, units] in ([['kcal', 'Calories (kcal)'], ['protein', 'Protein (g)']] as const)" :key="key" class="min-w-0 text-sm text-muted"><span class="sr-only">{{ label }} </span>{{ units }}<input :class="`${field} mt-1`" type="number" min="0" max="99999" step=".01" placeholder="—" :value="meals[index][key]" :disabled="!editable()" @input="updateMeal(index, key, ($event.target as HTMLInputElement).value)" /></label>
            </div>
          </div>
        </div>
      </section>
      <section v-else :class="`${panel} p-8 text-center`"><h2 class="text-xl font-bold">{{ library.length ? 'No template selected' : 'No diet templates yet' }}</h2><p class="mt-2 text-sm text-muted">{{ editable() ? 'Start with a new template or pick one from the library.' : 'Your gym has not saved any diet templates yet.' }}</p></section>
    </div>

    <Dialog v-if="action" :title="titles[action]" @close="action = null">
      <div class="space-y-4">
        <template v-if="action === 'copy'"><p class="text-sm text-muted">Choose a template to duplicate both diet variants into a new draft.</p><ul class="grid gap-2"><li v-for="template in library" :key="template.id"><button type="button" :class="`${button} w-full justify-between`" @click="create(template)">{{ template.name || 'Untitled template' }}<Glyph name="copy" /></button></li></ul></template>
        <template v-if="action === 'paste'"><label class="block text-sm text-muted">Paste tab-separated columns: day, meal, description, calories, protein (g). Calories and protein may be blank. Matching meals in {{ variant }} will be replaced.<textarea v-model="sheet" :class="`${field} mt-2 py-2.5`" rows="5" :placeholder="'Monday\tBreakfast\tIdli and sambar\t330\t'" @input="dialogError = ''" /></label><p v-if="dialogError" role="alert" class="text-sm text-gold">{{ dialogError }}</p><button type="button" :class="primary" @click="importSheet">Import meals</button></template>
        <template v-if="action === 'variant'"><p class="text-sm text-muted">Replace the full {{ variant }} week with meals from {{ other }}. This will update the draft only.</p><button type="button" :class="primary" @click="copyVariant">Replace {{ variant }} week</button></template>
        <template v-if="action === 'delete' && current"><p class="text-sm text-muted">Remove “{{ current.name || 'Untitled template' }}” and its meal plans from your library? Plans already given to members are not changed.</p><p v-if="dialogError" role="alert" class="text-sm text-gold">{{ dialogError }}</p><button type="button" :class="primary" @click="confirmDelete">Delete template</button></template>
      </div>
    </Dialog>
  </form>
</template>
