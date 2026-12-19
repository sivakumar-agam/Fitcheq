<script setup lang="ts">
import { computed, onBeforeUnmount, ref } from 'vue'
import Icon from '../figma/Icon.vue'
import { gymDays, gymTime, gymTimeZone, fromApi, hoursProblem, toApi, type GymProfile } from '../figma/gym-model'
import { notify } from '../figma/notice'
import Panel from '../figma/Panel.vue'
import { bordered, button, primary } from '../figma/tokens'
import { errorNotice, fieldClass, skeleton } from '../figma/trainer-ui'
import { api, can } from '../lib/api'
import { useAction, useLoad } from '../lib/useLoad'

// Edited in place, so it always loads fresh: a background refresh must never replace what is being typed.
const profile = ref<GymProfile | null>(null)
const draft = ref<GymProfile | null>(null)
const { loading, error, reload } = useLoad(async () => {
  const g = await api('/gym')
  profile.value = fromApi(g)
  draft.value = JSON.parse(JSON.stringify(profile.value))
  return g
}, { fresh: true })
const editable = () => can.manageStaff() && can.writable()
const { busy, error: saveError, run } = useAction()
const problem = ref('')
const copied = ref(false)
const now = ref(new Date())
const timer = setInterval(() => (now.value = new Date()), 15000)
onBeforeUnmount(() => clearInterval(timer))

const parts = computed(() => new Intl.DateTimeFormat('en-GB', { weekday: 'long', hour: '2-digit', minute: '2-digit', hourCycle: 'h23', timeZone: gymTimeZone }).formatToParts(now.value))
const part = (key: string) => parts.value.find((i) => i.type === key)?.value ?? ''
const today = computed(() => part('weekday'))
const currentTime = computed(() => `${part('hour')}:${part('minute')}`)
const todayHours = computed(() => profile.value?.hours[gymDays.indexOf(today.value)])
const sessions = computed(() => { const t = todayHours.value; return t && !t.closed ? [[t.opens, t.closes], [t.eveningOpens, t.eveningCloses]].filter(([s, e]) => s && e) : [] })
const active = computed(() => sessions.value.find(([s, e]) => currentTime.value >= s && currentTime.value < e))
const next = computed(() => sessions.value.find(([s]) => s > currentTime.value))
const dirty = computed(() => JSON.stringify(draft.value) !== JSON.stringify(profile.value))
const sessionFields = [['opens', 'closes'], ['eveningOpens', 'eveningCloses']] as const
const detailFields = [{ key: 'name', label: 'Gym name', type: 'text' }, { key: 'phone', label: 'Phone', type: 'tel' }, { key: 'address', label: 'Address', type: 'text' }] as const

function update(index: number, change: Partial<GymProfile['hours'][number]>) {
  Object.assign(draft.value!.hours[index], change)
  copied.value = false
  problem.value = ''
}
function copyMonday() {
  const d = draft.value!
  d.hours = d.hours.map((day, i) => (i > 0 && i < 6 ? { ...d.hours[0] } : day))
  problem.value = ''
  copied.value = true
}
function discard() { draft.value = JSON.parse(JSON.stringify(profile.value)); problem.value = ''; copied.value = false; saveError.value = '' }
async function save() {
  const d = draft.value!
  const details = { ...d, name: d.name.trim(), address: d.address.trim(), phone: d.phone.trim(), about: d.about.trim() }
  const bad = hoursProblem(details)
  if (bad) { problem.value = bad; return }
  problem.value = ''
  if (await run(() => api('/gym', { method: 'PUT', body: toApi(details) }))) {
    notify('Gym details were saved.')
    copied.value = false
    await reload()
  }
}
</script>

<template>
  <p v-if="error" role="alert" :class="errorNotice">{{ error }}</p>
  <div v-else-if="loading || !draft" class="space-y-5 pb-3"><div :class="`${skeleton} h-28`" /><div class="grid gap-5 @3xl:grid-cols-2"><div :class="`${skeleton} h-64`" /><div :class="`${skeleton} h-64`" /></div><div :class="`${skeleton} h-96`" /></div>
  <form v-else class="@container space-y-5 pb-3" @submit.prevent="save">
    <header :class="`${bordered} flex flex-wrap items-center justify-between gap-4 bg-linear-to-r from-[#2c2618] to-panel p-5 shadow-business-header sm:p-6`">
      <div class="flex items-start gap-4">
        <span class="grid size-12 shrink-0 place-items-center rounded-xl border border-gold/35 bg-gold/10 text-gold"><Icon name="building" :size="23" /></span>
        <div><p class="text-sm font-semibold text-gold">Gym settings</p><h1 class="mt-1 text-3xl font-extrabold tracking-tight">Gym profile</h1><p class="mt-2 text-sm text-muted">Manage your gym details and weekly opening hours.</p></div>
      </div>
      <button v-if="editable()" :class="`${primary} disabled:opacity-60`" type="submit" :disabled="busy"><Icon name="check" :size="17" />{{ busy ? 'Saving…' : 'Save gym details' }}</button>
    </header>

    <div class="grid gap-5 @3xl:grid-cols-[minmax(0,1.35fr)_minmax(0,1fr)]">
      <Panel title="Gym details">
        <template #action><span class="text-gold"><Icon name="building" /></span></template>
        <div class="grid gap-4 p-4 sm:grid-cols-2 sm:p-5">
          <label v-for="f in detailFields" :key="f.key" :class="`block min-w-0 text-sm font-semibold ${f.key === 'address' ? 'sm:col-span-2' : ''}`">{{ f.label }}<input v-model="draft[f.key]" :type="f.type" :required="f.key === 'name'" :disabled="!editable()" :class="`${fieldClass} mt-2 text-sm disabled:opacity-70`" @input="problem = ''" /></label>
          <label class="block min-w-0 text-sm font-semibold sm:col-span-2">About<textarea v-model="draft.about" rows="2" maxlength="1000" :disabled="!editable()" :class="`${fieldClass} mt-2 resize-y py-2.5 text-sm disabled:opacity-70`" /></label>
        </div>
      </Panel>
      <Panel title="Member preview">
        <template #action><span class="rounded-full border border-edge px-2.5 py-1 text-xs font-semibold text-muted">Gym tab</span></template>
        <div class="space-y-4 p-4 sm:p-5">
          <div class="rounded-xl border border-edge bg-canvas p-4">
            <div class="mb-3 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="clock" :size="16" />{{ active ? 'Open now' : 'Closed now' }}</div>
            <h3 class="text-xl font-bold break-words">{{ profile!.name }}</h3>
            <p class="mt-1 text-sm break-words text-muted">{{ profile!.address || 'No address yet' }}</p>
            <p v-if="profile!.about" class="mt-3 text-sm leading-relaxed break-words">{{ profile!.about }}</p>
            <a v-if="profile!.phone" class="mt-1 inline-flex min-h-11 items-center gap-2 text-sm font-semibold break-all text-gold underline-offset-4 hover:underline" :href="`tel:${profile!.phone.replace(/[^\d+]/g, '')}`"><Icon name="phone" :size="16" />{{ profile!.phone }}</a>
          </div>
          <div class="flex flex-wrap items-baseline justify-between gap-x-3 gap-y-1 text-sm"><span class="font-semibold">{{ today }} · IST</span><span class="text-muted">{{ active ? `Closes at ${gymTime(active[1])}` : next ? `Opens at ${gymTime(next[0])}` : 'No more sessions today' }}</span></div>
          <p class="text-sm text-muted">{{ dirty ? 'Save gym details to update this preview.' : 'Showing the saved profile, as members see it.' }}</p>
        </div>
      </Panel>
    </div>

    <section aria-labelledby="gym-hours-title" :class="`${bordered} shadow-business-card`">
      <header class="flex flex-wrap items-center justify-between gap-3 border-b border-edge p-4 sm:p-5">
        <div class="flex min-w-0 items-start gap-3"><span class="mt-0.5 text-gold"><Icon name="calendar" :size="20" /></span><div><h2 id="gym-hours-title" class="font-bold">Opening hours</h2><p class="mt-1 text-sm text-muted">Set up one or two sessions per day. Leave Session 2 blank if there’s no second shift.</p></div></div>
        <button v-if="editable()" type="button" :class="`${button} max-w-full whitespace-normal`" @click="copyMonday"><Icon :name="copied ? 'check' : 'renew'" :size="16" />Copy Monday to Tue–Sat</button>
      </header>
      <div role="status" class="sr-only">{{ copied ? 'Monday’s hours copied to Tuesday through Saturday.' : '' }}</div>
      <div class="divide-y divide-edge px-4 sm:px-5">
        <div v-for="(day, index) in draft.hours" :key="gymDays[index]" role="group" :aria-labelledby="`gym-day-${index}`" class="grid gap-2 py-2 @4xl:grid-cols-[minmax(8rem,.8fr)_auto_minmax(0,1fr)_minmax(0,1fr)] @4xl:items-center @4xl:gap-4">
          <div :id="`gym-day-${index}`" class="flex flex-wrap items-center gap-2 text-sm font-bold">{{ gymDays[index] }}<span v-if="gymDays[index] === today" class="rounded-full border border-gold/35 bg-gold/10 px-2 py-0.5 text-xs text-gold">Today</span></div>
          <label class="flex min-h-11 w-fit cursor-pointer items-center gap-2 pr-2 text-sm text-muted"><input type="checkbox" :checked="day.closed" :disabled="!editable()" class="size-4 accent-gold" @change="update(index, { closed: ($event.target as HTMLInputElement).checked })" />Closed</label>
          <p v-if="day.closed" class="text-sm text-muted @4xl:col-span-2">No sessions scheduled</p>
          <template v-else>
            <div v-for="([start, end], session) in sessionFields" :key="start" class="min-w-0">
              <p class="mb-1 text-sm text-muted">Session {{ session + 1 }}</p>
              <div class="grid grid-cols-[minmax(0,1fr)_auto_minmax(0,1fr)] items-center gap-1.5">
                <input type="time" :aria-label="`${gymDays[index]}, session ${session + 1}, opening time`" :value="day[start]" :disabled="!editable()" class="min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-1 text-sm text-ink sm:px-2" @input="update(index, { [start]: ($event.target as HTMLInputElement).value })" />
                <span class="text-sm text-muted" aria-hidden="true">to</span>
                <input type="time" :aria-label="`${gymDays[index]}, session ${session + 1}, closing time`" :value="day[end]" :disabled="!editable()" class="min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-1 text-sm text-ink sm:px-2" @input="update(index, { [end]: ($event.target as HTMLInputElement).value })" />
              </div>
            </div>
          </template>
        </div>
      </div>
    </section>
    <p v-if="problem || saveError" role="alert" class="rounded-xl border border-gold/40 bg-gold/10 p-4 text-sm text-gold">{{ problem || saveError }}</p>
    <footer class="flex flex-wrap items-center justify-between gap-3 border-t border-edge pt-4"><p class="text-sm text-muted">{{ editable() ? 'Changes are saved to your gym and shown to members in their app.' : 'Only owners and administrators can change the gym profile.' }}</p><div v-if="editable()" class="flex flex-wrap gap-2"><button v-if="dirty" type="button" :class="button" @click="discard">Discard changes</button><button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`"><Icon name="check" :size="17" />{{ busy ? 'Saving…' : 'Save gym details' }}</button></div></footer>
  </form>
</template>
