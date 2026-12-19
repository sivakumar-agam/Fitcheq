<script setup lang="ts">
import { computed, nextTick, ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import FacilityCard from '../figma/facility-card.vue'
import { facilityCategories, facilityStatuses, fromApi, toApi, type Facility, type FacilityCategory, type FacilityStatus } from '../figma/facility-model'
import Icon from '../figma/Icon.vue'
import { notify } from '../figma/notice'
import type { IconName } from '../figma/paths'
import { bordered, button, field, primary } from '../figma/tokens'
import TrainerField from '../figma/trainer-field.vue'
import TrainerGroup from '../figma/trainer-group.vue'
import TrainerOnboarding from '../figma/trainer-onboarding.vue'
import { errorNotice, formOf, onboardingInput, skeleton } from '../figma/trainer-ui'
import { api, can } from '../lib/api'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(async () => (await api<any[]>('/facilities')).map(fromApi))
const editable = () => can.manageStaff() && can.writable()
const items = computed<Facility[]>(() => data.value ?? [])
const category = ref<FacilityCategory | 'All categories'>('All categories')
const status = ref<FacilityStatus | ''>('')
const query = ref('')
const editor = ref<{ item?: Facility } | null>(null)
const removing = ref(false)
const { busy, error: formError, run } = useAction()
let trigger: HTMLElement | null = null
const addButton = ref<HTMLButtonElement>()

const categoryIcon: Record<FacilityCategory, IconName> = { Amenities: 'building', Cardio: 'line', Functional: 'grid', Machines: 'bars', Strength: 'logo' }
const matches = (item: { name: string; note: string; category: string; status: string }) => (category.value === 'All categories' || item.category === category.value) && (!status.value || item.status === status.value) && `${item.name} ${item.note}`.toLowerCase().includes(query.value.trim().toLowerCase())
const visibleItems = computed(() => items.value.filter(matches))
const stats = computed(() => [
  { label: 'Inventory entries', value: items.value.length, icon: 'grid' as IconName },
  { label: 'Total quantity', value: items.value.reduce((s, i) => s + i.quantity, 0), icon: 'bars' as IconName },
  { label: 'Under repair', value: items.value.filter((i) => i.status === 'Under repair').length, icon: 'alert' as IconName },
])
const categoryCount = (c: string) => (c === 'All categories' ? items.value.length : items.value.filter((i) => i.category === c).length)
function resetFilters() { category.value = 'All categories'; status.value = ''; query.value = '' }
function open(item?: Facility, event?: Event) { formError.value = ''; trigger = (event?.currentTarget as HTMLElement) ?? addButton.value ?? null; editor.value = { item }; newName.value = ''; newCategory.value = category.value === 'All categories' ? 'Amenities' : category.value; newQty.value = '1'; newStatus.value = status.value || 'In service' }
function close() { editor.value = null; nextTick(() => (trigger?.isConnected ? trigger : addButton.value)?.focus()) }

const newName = ref('')
const newCategory = ref<FacilityCategory>('Amenities')
const newQty = ref('1')
const newStatus = ref<FacilityStatus>('In service')

async function save(form: FormData) {
  const name = String(form.get('name') ?? '').trim()
  const quantity = Number(form.get('quantity'))
  if (!name || !Number.isSafeInteger(quantity) || quantity < 1 || quantity > 999999) return
  const next = { name, quantity, category: form.get('category') as FacilityCategory, status: form.get('status') as FacilityStatus, note: String(form.get('note') ?? '').trim() }
  const existing = editor.value?.item
  if (await run(() => (existing ? api(`/facilities/${existing.id}`, { method: 'PATCH', body: toApi(next) }) : api('/facilities', { body: toApi(next, true) })))) {
    if (!matches(next)) resetFilters()
    notify(`${name} was ${existing ? 'updated' : 'added'}.`)
    close()
    await reload()
  }
}
async function remove() {
  const item = editor.value?.item
  if (!item) return
  removing.value = true
  const ok = await run(() => api(`/facilities/${item.id}`, { method: 'DELETE' }))
  removing.value = false
  if (ok) { notify(`${item.name} was deleted.`); close(); await reload() }
}
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header :class="`${bordered} overflow-hidden bg-linear-to-br from-[#302717] via-[#221f18] to-panel shadow-business-header`">
      <div class="flex flex-wrap items-end justify-between gap-4 p-5 sm:p-6">
        <div class="min-w-0"><p class="flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="building" :size="17" />Gym operations</p><h1 class="mt-2 text-3xl font-extrabold tracking-tight sm:text-4xl">Facilities</h1><p class="mt-2 text-sm text-muted">Track equipment, amenities, and what’s ready to use.</p></div>
        <button v-if="editable()" ref="addButton" type="button" :class="primary" @click="open(undefined, $event)"><Icon name="plus" :size="18" />Add facility</button>
      </div>
      <dl class="grid gap-px border-t border-edge bg-edge @lg:grid-cols-3">
        <div v-for="s in stats" :key="s.label" class="flex min-w-0 items-center gap-3 bg-[#1b1b1d] px-5 py-3 sm:px-6"><span class="grid size-9 shrink-0 place-items-center rounded-lg border border-edge bg-panel text-gold"><Icon :name="s.icon" :size="17" /></span><div><dt class="text-sm text-muted">{{ s.label }}</dt><dd class="text-xl font-bold tabular-nums">{{ s.value }}</dd></div></div>
      </dl>
    </header>

    <p v-if="error" role="alert" :class="errorNotice">{{ error }}</p>
    <div v-else-if="loading && !data" class="grid items-start gap-5 @4xl:grid-cols-[190px_minmax(0,1fr)]"><div :class="`${skeleton} h-64`" /><div class="grid gap-3 @xl:grid-cols-2"><div v-for="n in 4" :key="n" :class="`${skeleton} h-44`" /></div></div>
    <div v-else-if="data" class="grid items-start gap-5 @4xl:grid-cols-[190px_minmax(0,1fr)]">
      <aside aria-labelledby="facility-categories" :class="`${bordered} min-w-0 p-3`">
        <h2 id="facility-categories" class="px-2 pt-1 pb-2 text-sm font-bold">Categories</h2>
        <div class="grid gap-1 min-[420px]:grid-cols-2 @4xl:grid-cols-1">
          <button v-for="value in (['All categories', ...facilityCategories] as const)" :key="value" type="button" :aria-pressed="category === value" :class="`flex min-h-11 min-w-0 items-center gap-2 rounded-lg border px-2 text-left text-sm font-semibold ${category === value ? 'border-gold/35 bg-gold/10 text-gold' : 'border-transparent text-muted hover:bg-canvas hover:text-ink'}`" @click="category = value">
            <Icon :name="value === 'All categories' ? 'grid' : categoryIcon[value]" :size="16" /><span class="flex-1">{{ value }}</span><span class="tabular-nums">{{ categoryCount(value) }}</span>
          </button>
        </div>
      </aside>
      <section aria-labelledby="facility-inventory" class="min-w-0 space-y-4">
        <div :class="`${bordered} flex flex-wrap items-end justify-between gap-3 p-4`">
          <div><h2 id="facility-inventory" class="text-lg font-bold">Equipment &amp; amenities</h2><p role="status" class="mt-1 text-sm text-muted">{{ visibleItems.length }} of {{ items.length }} entries</p></div>
          <div class="flex min-w-0 flex-wrap items-center gap-2">
            <label class="relative block min-w-44 flex-1"><span class="sr-only">Search facilities</span><span class="pointer-events-none absolute inset-y-0 left-3 flex items-center text-muted"><Icon name="search" :size="17" /></span><input v-model="query" type="search" placeholder="Search facilities" :class="`${field} mt-0 pl-9 placeholder:text-muted`" /></label>
            <label class="block"><span class="sr-only">Filter by status</span><select v-model="status" :class="`${field} mt-0`"><option value="">All statuses</option><option v-for="v in facilityStatuses" :key="v">{{ v }}</option></select></label>
          </div>
        </div>
        <ul v-if="visibleItems.length" class="grid gap-3 @xl:grid-cols-2 @6xl:grid-cols-3"><FacilityCard v-for="item in visibleItems" :key="item.id" :item="item" :editable="editable()" @edit="open(item, $event)" /></ul>
        <div v-else :class="`${bordered} p-8 text-center`"><h3 class="font-bold">{{ items.length ? 'No matching facilities' : 'No facilities listed yet' }}</h3><p class="mt-1 text-sm text-muted">{{ items.length ? 'Try a different search or clear the filters.' : 'List your equipment and areas (cardio floor, steam room, lockers) so members know what is available.' }}</p><button v-if="items.length" type="button" :class="`${button} mt-4`" @click="resetFilters">Clear filters</button><button v-else-if="editable()" type="button" :class="`${button} mt-4`" @click="open(undefined, $event)">Add the first one</button></div>
      </section>
    </div>

    <TrainerOnboarding v-if="editor && !editor.item" kind="facility" description="Add equipment or an amenity to your gym inventory." :name="newName" :preview-detail="`${newCategory} · Qty ${newQty || '—'} · ${newStatus}`" :busy="busy" :error="formError" footnote="Shown to members in their app" submit-label="Add facility" @submit="save" @dismiss="close">
      <TrainerGroup number="01" title="Facility details" note="Identify the equipment or amenity and record its quantity.">
        <TrainerField label="Name (required)" wide><input v-model="newName" name="name" required pattern=".*\S.*" maxlength="100" placeholder="e.g. Treadmill" :class="onboardingInput" /></TrainerField>
        <TrainerField label="Category"><select v-model="newCategory" name="category" :class="onboardingInput"><option v-for="v in facilityCategories" :key="v">{{ v }}</option></select></TrainerField>
        <TrainerField label="Quantity"><input v-model="newQty" name="quantity" type="number" min="1" max="999999" step="1" required :class="onboardingInput" /></TrainerField>
      </TrainerGroup>
      <TrainerGroup number="02" title="Availability" note="Set its current status and give members any useful instructions.">
        <TrainerField label="Status" wide><select v-model="newStatus" name="status" :class="onboardingInput"><option v-for="v in facilityStatuses" :key="v">{{ v }}</option></select></TrainerField>
        <TrainerField label="Note for members (optional)" wide><textarea name="note" rows="2" maxlength="240" placeholder="e.g. Ask a trainer for an introduction." :class="`${onboardingInput} resize-y py-2.5`" /></TrainerField>
      </TrainerGroup>
    </TrainerOnboarding>

    <Dialog v-if="editor?.item" title="Edit facility" @close="close">
      <form class="space-y-4" @submit.prevent="save(formOf($event))">
        <p class="text-sm text-muted">Changes are saved to your gym and shown to members in their app.</p>
        <label class="block text-sm font-semibold">Name<input :class="field" name="name" required pattern=".*\S.*" maxlength="100" :value="editor.item.name" /></label>
        <div class="grid grid-cols-2 gap-3">
          <label class="min-w-0 text-sm font-semibold">Category<select name="category" :class="field" :value="editor.item.category"><option v-for="v in facilityCategories" :key="v">{{ v }}</option></select></label>
          <label class="min-w-0 text-sm font-semibold">Quantity<input name="quantity" type="number" min="1" max="999999" step="1" required :class="field" :value="editor.item.quantity" /></label>
        </div>
        <label class="block text-sm font-semibold">Status<select name="status" :class="field" :value="editor.item.status"><option v-for="v in facilityStatuses" :key="v">{{ v }}</option></select></label>
        <label class="block text-sm font-semibold">Note for members<textarea name="note" rows="2" maxlength="240" :class="`${field} resize-y py-2.5`" :value="editor.item.note" /></label>
        <p v-if="formError" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`">{{ busy && !removing ? 'Saving…' : 'Save changes' }}</button><button type="button" :disabled="busy" :class="`${button} text-gold`" @click="remove">{{ removing ? 'Deleting…' : 'Delete facility' }}</button></div>
      </form>
    </Dialog>
  </div>
</template>
