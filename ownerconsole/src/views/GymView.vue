<script setup lang="ts">
import { reactive, ref } from 'vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const DAYS = [['mon', 'Mon'], ['tue', 'Tue'], ['wed', 'Wed'], ['thu', 'Thu'], ['fri', 'Fri'], ['sat', 'Sat'], ['sun', 'Sun']] as const
// Edited in place, so it always loads fresh: a background refresh must never replace what is being typed.
const { data, loading, error, reload } = useLoad(async () => {
  const g = await api('/gym')
  Object.assign(form, { phone: g.phone ?? '', address: g.address ?? '', about: g.about ?? '', hours: JSON.parse(JSON.stringify(g.hours)) })
  return g
}, { fresh: true })
const form = reactive<any>({ phone: '', address: '', about: '', hours: {} })
const { busy, error: formError, run } = useAction()
const saved = ref(false)
const editable = () => can.manageStaff() && can.writable()

function toggleClosed(day: string) {
  const d = form.hours[day]
  d.closed = !d.closed
  if (!d.closed && !d.sessions.length) d.sessions.push({ open: '06:00', close: '21:00' })
}
function addSession(day: string) {
  const d = form.hours[day]
  if (d.sessions.length < 2) d.sessions.push({ open: '17:00', close: '21:00' })
}
function copyToAll(day: string) {
  for (const [k] of DAYS) if (k !== day) form.hours[k] = JSON.parse(JSON.stringify(form.hours[day]))
  toast('Hours copied to every day')
}
async function save() {
  saved.value = false
  const body = { phone: form.phone || undefined, address: form.address || undefined, about: form.about || undefined, hours: form.hours }
  if (await run(() => api('/gym', { method: 'PUT', body }))) {
    saved.value = true
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Gym profile" eyebrow="Management" icon="clock" description="Contact details and opening hours. Members see this in their app, with whether you are open right now.">
    <template v-if="data" #badges><span class="badge" :class="data.openNow.open ? 'success' : ''">{{ data.openNow.label }}</span></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="2" />
  <form v-else class="grid c2" @submit.prevent="save">
    <div class="card stack">
      <h2 class="card-title"><Icon name="building" />Details</h2>
      <label class="field"><span>Gym name</span><input class="input" :value="data.name" disabled /><span class="muted small">The name and city are managed with your Fitcheq plan.</span></label>
      <label class="field"><span>Phone</span><input v-model="form.phone" class="input" maxlength="30" inputmode="tel" :disabled="!editable()" /></label>
      <label class="field"><span>Address</span><input v-model="form.address" class="input" maxlength="300" :disabled="!editable()" /></label>
      <label class="field"><span>About</span><textarea v-model="form.about" class="input" rows="4" maxlength="1000" placeholder="What makes your gym a good place to train" :disabled="!editable()"></textarea></label>
    </div>
    <div class="card stack">
      <h2 class="card-title"><Icon name="clock" />Opening hours</h2>
      <div v-for="[k, name] in DAYS" :key="k" class="hours-row">
        <b class="hours-day">{{ name }}</b>
        <div class="stack-sm grow">
          <label class="check"><input type="checkbox" :checked="form.hours[k].closed" :disabled="!editable()" @change="toggleClosed(k)" /><span>Closed</span></label>
          <div v-for="(s, i) in form.hours[k].sessions" v-show="!form.hours[k].closed" :key="i" class="hours-session">
            <input v-model="s.open" class="input" type="time" :aria-label="name + ' opens'" :disabled="!editable()" />
            <span class="muted">to</span>
            <input v-model="s.close" class="input" type="time" :aria-label="name + ' closes'" :disabled="!editable()" />
            <button v-if="editable() && form.hours[k].sessions.length > 1" type="button" class="btn ghost sm" @click="form.hours[k].sessions.splice(i, 1)">Remove</button>
          </div>
          <div v-if="editable() && !form.hours[k].closed" class="row" style="gap: 6px">
            <button v-if="form.hours[k].sessions.length < 2" type="button" class="btn sm" @click="addSession(k)"><Icon name="plus" :size="14" />Add a second session</button>
            <button type="button" class="btn ghost sm" @click="copyToAll(k)"><Icon name="copy" :size="14" />Copy to all days</button>
          </div>
        </div>
      </div>
    </div>
    <div v-if="editable()" class="savebar" style="grid-column: 1 / -1">
      <button class="btn primary" :disabled="busy"><Icon name="check" :size="16" />{{ busy ? 'Saving…' : 'Save gym profile' }}</button>
      <span v-if="saved" class="notice success" role="status">Saved.</span>
      <span v-if="formError" class="notice danger" role="alert">{{ formError }}</span>
    </div>
  </form>
</template>

<style scoped>
.hours-row { display: flex; align-items: flex-start; gap: 12px; padding-bottom: 10px; border-bottom: 1px solid var(--divider); }
.hours-row:last-child { border-bottom: 0; padding-bottom: 0; }
.hours-day { width: 40px; padding-top: 1px; flex: none; }
.hours-session { display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
.hours-session .input { width: 120px; flex: 0 1 120px; min-width: 96px; }
</style>
