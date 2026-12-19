<script setup lang="ts">
import { reactive, ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import Glyph from '../figma/diet-glyph.vue'
import { notify } from '../figma/notice'
import { button, field, primary } from '../figma/tokens'
import { api, can, errorText } from '../lib/api'
import { useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/posts'), { fresh: true })
const adding = ref(false)
const removing = ref<any>(null)
const form = reactive({ kind: 'message', title: '', body: '', eventOn: '' })
const busy = ref(false)
const formError = ref('')
const editable = () => can.manageStaff() && can.writable()
const dateText = (d: string) => new Date(`${d}T00:00:00`).toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short' })
const notice = 'rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold'

function open() {
  formError.value = ''
  Object.assign(form, { kind: 'message', title: '', body: '', eventOn: '' })
  adding.value = true
}
async function attempt(action: () => Promise<unknown>, message: string): Promise<boolean> {
  busy.value = true
  formError.value = ''
  try {
    await action()
    await reload()
    notify(message)
    return true
  } catch (e) {
    formError.value = errorText(e)
    return false
  } finally {
    busy.value = false
  }
}
async function save() {
  const body = { kind: form.kind, title: form.title.trim(), body: form.body, eventOn: form.kind === 'event' ? form.eventOn || undefined : undefined }
  if (await attempt(() => api('/posts', { body }), 'Posted. Your members will see it in their app.')) adding.value = false
}
async function remove() {
  if (await attempt(() => api(`/posts/${removing.value.id}`, { method: 'DELETE' }), 'Post deleted.')) removing.value = null
}
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 340 160" class="pointer-events-none absolute -right-6 -bottom-16 -z-10 w-[360px] text-gold/20" fill="none" stroke="currentColor"><circle v-for="radius in [32, 50, 68, 86, 104]" :key="radius" cx="218" cy="91" :r="radius" /></svg>
      <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Glyph name="megaphone" :size="17" />Member communication</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Events and messages</h1><p class="mt-2 text-sm leading-6 text-muted">Announcements your members see in their app. Past events drop off after a day.</p></div>
      <button v-if="editable()" type="button" :class="primary" @click="open()"><Glyph name="plus" />New post</button>
    </header>

    <p v-if="error" role="alert" :class="notice">{{ error }}</p>
    <ul v-else-if="loading" class="grid gap-3" aria-busy="true"><li v-for="n in 3" :key="n" class="h-24 animate-pulse rounded-2xl bg-white/5" /></ul>
    <div v-else-if="data && !data.length" class="rounded-2xl border border-edge bg-[#19191b] p-8 text-center">
      <span class="mx-auto grid size-10 place-items-center rounded-xl border border-gold/35 bg-gold/10 text-gold"><Glyph name="megaphone" /></span>
      <h2 class="mt-4 text-lg font-bold">Nothing posted yet</h2><p class="mx-auto mt-1 max-w-md text-sm text-muted">Share a holiday closure, a new batch timing or a weekend event. It shows on every member's home screen.</p>
      <button v-if="editable()" type="button" :class="`${primary} mt-4`" @click="open()"><Glyph name="plus" />Write the first one</button>
    </div>
    <ul v-else class="grid gap-3">
      <li v-for="p in data" :key="p.id" class="flex min-w-0 flex-wrap items-start justify-between gap-3 rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5">
        <div class="flex min-w-0 flex-1 items-start gap-3">
          <span :class="`grid size-10 shrink-0 place-items-center rounded-lg border ${p.kind === 'event' ? 'border-[#534522] bg-[#302819] text-gold' : 'border-edge bg-canvas text-muted'}`"><Glyph :name="p.kind === 'event' ? 'calendar' : 'megaphone'" /></span>
          <div class="min-w-0"><span :class="`inline-flex rounded-full border px-2.5 py-1 text-xs font-bold ${p.kind === 'event' ? 'border-gold/35 bg-gold/10 text-gold' : 'border-edge bg-canvas text-muted'}`">{{ p.kind === 'event' ? 'Event · ' + dateText(p.eventOn) : 'Message' }}</span>
            <h2 class="mt-2 font-bold wrap-break-word">{{ p.title }}</h2><p v-if="p.body" class="mt-1 text-sm whitespace-pre-wrap wrap-break-word text-muted">{{ p.body }}</p></div>
        </div>
        <button v-if="editable()" type="button" :class="button" :aria-label="`Delete post ${p.title}`" @click="formError = ''; removing = p"><Glyph name="trash" />Delete</button>
      </li>
    </ul>

    <Dialog v-if="adding" title="New post" @close="adding = false">
      <form class="space-y-4" @submit.prevent="save">
        <div role="group" aria-label="Kind" class="inline-flex flex-wrap gap-1 rounded-xl border border-edge bg-canvas p-1"><button v-for="k in (['message', 'event'] as const)" :key="k" type="button" :aria-pressed="form.kind === k" :class="`inline-flex min-h-11 items-center gap-2 rounded-lg px-3 text-sm font-semibold ${form.kind === k ? 'bg-gold text-[#151105]' : 'text-muted hover:text-ink'}`" @click="form.kind = k"><Glyph :name="k === 'event' ? 'calendar' : 'megaphone'" :size="16" />{{ k === 'event' ? 'Event' : 'Message' }}</button></div>
        <label class="block text-sm font-semibold">Title<input v-model="form.title" required maxlength="120" :class="field" placeholder="Gym closed on Sunday" /></label>
        <label v-if="form.kind === 'event'" class="block text-sm font-semibold">Date<input v-model="form.eventOn" type="date" required :class="field" /></label>
        <label class="block text-sm font-semibold">Details<textarea v-model="form.body" rows="3" maxlength="2000" :class="`${field} py-2.5`" placeholder="Timings, what to bring, who to ask" /></label>
        <p v-if="formError" role="alert" :class="notice">{{ formError }}</p>
        <button type="submit" :class="primary" :disabled="busy"><Glyph name="check" />{{ busy ? 'Posting…' : 'Post to members' }}</button>
      </form>
    </Dialog>
    <Dialog v-if="removing" title="Delete post?" @close="removing = null">
      <div class="space-y-4"><p class="text-sm text-muted">“{{ removing.title }}” will disappear from your members' app.</p>
        <p v-if="formError" role="alert" :class="notice">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="button" :class="button" @click="removing = null">Cancel</button><button type="button" :class="primary" :disabled="busy" @click="remove">Delete post</button></div></div>
    </Dialog>
  </div>
</template>
