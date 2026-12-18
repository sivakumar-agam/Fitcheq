<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import { api, can } from '../lib/api'
import { MEAL_SLOTS } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api('/library'))
const editable = () => can.coach() && can.writable()
const dialog = ref<'workout' | 'diet' | null>(null)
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
  const ok = await run(() =>
    dialog.value === 'workout'
      ? api('/library/workouts', { body: { name: w.name, details: w.details } })
      : api('/library/diet-templates', { body: { name: d.name, dietType: d.dietType, meals: d.meals.map((m, i) => ({ slot: i + 1, description: m.description.trim(), calories: m.calories === '' ? undefined : m.calories })).filter((m) => m.description) } }),
  )
  if (ok) {
    dialog.value = null
    await reload()
  }
}
async function remove(path: string) {
  if (confirm('Delete this? Plans already given to members are not changed.') && (await run(() => api(path, { method: 'DELETE' })))) await reload()
}
</script>

<template>
  <div class="page-head">
    <div><h1>Workouts and diets</h1><p class="muted">Your reusable workouts and one-day diet templates. Use them in a member's plan to save time.</p></div>
    <div v-if="editable()" class="row"><button class="btn" @click="open('workout')">New workout</button><button class="btn primary" @click="open('diet')">New diet template</button></div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else-if="data" class="grid c2">
    <div class="card flush">
      <div class="card-head"><h2>Workouts</h2></div>
      <p v-if="!data.workouts.length" class="empty">No workouts yet.</p>
      <table v-else><tbody><tr v-for="x in data.workouts" :key="x.id"><td><b>{{ x.name }}</b><div class="muted small" style="white-space: pre-wrap">{{ x.details }}</div></td><td class="right"><button v-if="editable()" class="btn sm ghost" @click="remove(`/library/workouts/${x.id}`)">Delete</button></td></tr></tbody></table>
    </div>
    <div class="card flush">
      <div class="card-head"><h2>Diet templates</h2></div>
      <p v-if="!data.dietTemplates.length" class="empty">No diet templates yet.</p>
      <table v-else><tbody><tr v-for="x in data.dietTemplates" :key="x.id"><td><b>{{ x.name }}</b> <span class="chip">{{ x.dietType === 'veg' ? 'Veg' : 'Non-veg' }}</span><div class="muted small">{{ x.meals.map((m: any) => m.description).join(' · ') }}</div></td><td class="right"><button v-if="editable()" class="btn sm ghost" @click="remove(`/library/diet-templates/${x.id}`)">Delete</button></td></tr></tbody></table>
    </div>
  </div>
  <AppDialog v-if="dialog" open :title="dialog === 'workout' ? 'New workout' : 'New diet template'" confirm-label="Save" :busy="busy" :error="formError" @close="dialog = null" @confirm="save">
    <template v-if="dialog === 'workout'">
      <label class="field"><span>Name</span><input v-model="w.name" class="input" required maxlength="120" /></label>
      <label class="field"><span>Details</span><textarea v-model="w.details" class="input" rows="6" maxlength="4000" placeholder="Exercises, sets and reps"></textarea></label>
    </template>
    <template v-else>
      <div class="form-grid"><label class="field"><span>Name</span><input v-model="d.name" class="input" required maxlength="120" /></label>
      <label class="field"><span>Diet</span><select v-model="d.dietType" class="input"><option value="veg">Vegetarian</option><option value="non_veg">Non-vegetarian</option></select></label></div>
      <div v-for="(slot, i) in MEAL_SLOTS" :key="slot" class="stack-sm">
        <div class="row" style="flex-wrap: nowrap"><span style="width: 110px" class="small"><b>{{ slot }}</b></span><input v-model="d.meals[i].description" class="input" maxlength="300" :aria-label="slot" /><input v-model.number="d.meals[i].calories" class="input" type="number" min="0" placeholder="kcal" style="width: 90px" :aria-label="`${slot} calories`" /></div>
      </div>
    </template>
  </AppDialog>
</template>
