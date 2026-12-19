<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { MEAL_SLOTS } from '../lib/format'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api('/library'))
const editable = () => can.coach() && can.writable()
const dialog = ref<'workout' | 'diet' | null>(null)
const removing = ref<{ path: string; name: string } | null>(null)
const { busy, error: formError, run } = useAction()
const w = reactive({ name: '', details: '' })
const d = reactive({ name: '', dietType: 'veg', meals: MEAL_SLOTS.map(() => ({ description: '', calories: '' as number | '' })) })

function open(kind: 'workout' | 'diet') {
  formError.value = ''
  Object.assign(w, { name: '', details: '' })
  Object.assign(d, { name: '', dietType: 'veg', meals: MEAL_SLOTS.map(() => ({ description: '', calories: '' })) })
  dialog.value = kind
}
async function save() {
  const kind = dialog.value
  const ok = await run(() =>
    kind === 'workout'
      ? api('/library/workouts', { body: { name: w.name, details: w.details } })
      : api('/library/diet-templates', { body: { name: d.name, dietType: d.dietType, meals: d.meals.map((m, i) => ({ slot: i + 1, description: m.description.trim(), calories: m.calories === '' ? undefined : m.calories })).filter((m) => m.description) } }),
  )
  if (ok) {
    dialog.value = null
    toast(kind === 'workout' ? 'Workout added to your library' : 'Diet template added to your library')
    await reload()
  }
}
function askRemove(path: string, name: string) {
  formError.value = ''
  removing.value = { path, name }
}
async function remove() {
  if (await run(() => api(removing.value!.path, { method: 'DELETE' }))) {
    removing.value = null
    toast('Deleted from your library')
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Workouts and diets" eyebrow="Management" icon="book" description="Your reusable workouts and one-day diet templates. Use them in a member's plan to save time.">
    <template v-if="editable()" #actions>
      <button class="btn" type="button" @click="open('workout')"><Icon name="dumbbell" :size="16" />New workout</button>
      <button class="btn primary" type="button" @click="open('diet')"><Icon name="plus" :size="16" />New diet template</button>
    </template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="2" />
  <div v-else-if="data" class="grid c2" style="align-items: start">
    <div class="card flush">
      <div class="card-head"><h2><Icon name="dumbbell" />Workouts</h2><span class="chip">{{ data.workouts.length }}</span></div>
      <EmptyState v-if="!data.workouts.length" compact icon="dumbbell" title="No workouts yet" text="Save a push day or a leg day once, then drop it into any member's plan.">
        <button v-if="editable()" class="btn sm" type="button" @click="open('workout')"><Icon name="plus" :size="14" />New workout</button>
      </EmptyState>
      <div v-for="x in data.workouts" :key="x.id" class="list-row" style="align-items: flex-start">
        <div class="list-main" style="align-items: flex-start"><div><b>{{ x.name }}</b><div class="muted small" style="white-space: pre-wrap">{{ x.details }}</div></div></div>
        <button v-if="editable()" class="icon-plain" type="button" :aria-label="`Delete workout ${x.name}`" title="Delete" @click="askRemove(`/library/workouts/${x.id}`, x.name)"><Icon name="trash" :size="16" /></button>
      </div>
    </div>
    <div class="card flush">
      <div class="card-head"><h2><Icon name="utensils" />Diet templates</h2><span class="chip">{{ data.dietTemplates.length }}</span></div>
      <EmptyState v-if="!data.dietTemplates.length" compact icon="utensils" title="No diet templates yet" text="A template is one day of meals. Fill a member's week from it in two clicks.">
        <button v-if="editable()" class="btn sm" type="button" @click="open('diet')"><Icon name="plus" :size="14" />New diet template</button>
      </EmptyState>
      <div v-for="x in data.dietTemplates" :key="x.id" class="list-row" style="align-items: flex-start">
        <div class="list-main" style="align-items: flex-start"><div><b>{{ x.name }}</b> <span class="chip"><span class="dot" :class="x.dietType === 'veg' ? 'success' : 'danger'"></span>{{ x.dietType === 'veg' ? 'Veg' : 'Non-veg' }}</span><div class="muted small">{{ x.meals.map((m: any) => m.description).join(' · ') }}</div></div></div>
        <button v-if="editable()" class="icon-plain" type="button" :aria-label="`Delete diet template ${x.name}`" title="Delete" @click="askRemove(`/library/diet-templates/${x.id}`, x.name)"><Icon name="trash" :size="16" /></button>
      </div>
    </div>
  </div>
  <AppDialog v-if="dialog" open :title="dialog === 'workout' ? 'New workout' : 'New diet template'" confirm-label="Save" :busy="busy" :error="formError" @close="dialog = null" @confirm="save">
    <template v-if="dialog === 'workout'">
      <label class="field"><span>Name</span><input v-model="w.name" class="input" required maxlength="120" placeholder="Push day" /></label>
      <label class="field"><span>Details</span><textarea v-model="w.details" class="input" rows="6" maxlength="4000" placeholder="Exercises, sets and reps"></textarea></label>
    </template>
    <template v-else>
      <div class="form-grid"><label class="field"><span>Name</span><input v-model="d.name" class="input" required maxlength="120" placeholder="Fat loss, 1600 kcal" /></label>
      <label class="field"><span>Diet</span><select v-model="d.dietType" class="input"><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label></div>
      <div v-for="(slot, i) in MEAL_SLOTS" :key="slot" class="meal-row">
        <span class="small"><b>{{ slot }}</b></span><input v-model="d.meals[i].description" class="input" maxlength="300" :aria-label="slot" /><input v-model.number="d.meals[i].calories" class="input" type="number" min="0" placeholder="kcal" :aria-label="`${slot} calories`" />
      </div>
    </template>
  </AppDialog>
  <AppDialog v-if="removing" open :title="`Delete ${removing.name}?`" confirm-label="Delete" danger :busy="busy" :error="formError" @close="removing = null" @confirm="remove">
    <p>It is removed from your library. Plans already given to members are not changed.</p>
  </AppDialog>
</template>

<style scoped>
.meal-row { display: grid; grid-template-columns: 104px minmax(0, 1fr) 84px; gap: 8px; align-items: center; }
@media (max-width: 560px) { .meal-row { grid-template-columns: minmax(0, 1fr) 84px; } .meal-row > span { grid-column: 1 / -1; } }
</style>
