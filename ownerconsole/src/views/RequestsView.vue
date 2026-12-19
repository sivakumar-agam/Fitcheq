<script setup lang="ts">
import { ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import Glyph from '../figma/diet-glyph.vue'
import { notify } from '../figma/notice'
import { button, primary } from '../figma/tokens'
import { api, can, errorText } from '../lib/api'
import { label } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/deletion-requests'), { fresh: true })
const target = ref<{ r: any; status: 'done' | 'ignored' } | null>(null)
const busy = ref(false)
const formError = ref('')
const editable = () => can.manageStaff() && can.writable()
const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()
const notice = 'rounded-lg border border-gold/45 bg-gold/10 px-3 py-2 text-sm text-gold'
async function resolve() {
  const approved = target.value!.status === 'done'
  busy.value = true
  formError.value = ''
  try {
    await api(`/deletion-requests/${target.value!.r.id}`, { method: 'PATCH', body: { status: target.value!.status } })
    target.value = null
    notify(approved ? 'Deletion approved.' : 'Request closed. The account is kept.')
    await reload()
  } catch (e) {
    formError.value = errorText(e)
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 340 160" class="pointer-events-none absolute -right-6 -bottom-16 -z-10 w-[360px] text-gold/20" fill="none" stroke="currentColor"><circle v-for="radius in [32, 50, 68, 86, 104]" :key="radius" cx="218" cy="91" :r="radius" /></svg>
      <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Glyph name="userx" :size="17" />Account requests</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Deletion requests</h1><p class="mt-2 max-w-2xl text-sm leading-6 text-muted">People who asked to have their account removed. Approving archives a member, or switches off a staff login. Payment records are kept.</p></div>
      <span v-if="data?.length" class="rounded-full border border-gold/35 bg-gold/10 px-3 py-1.5 text-sm font-bold text-gold tabular-nums">{{ data.length }} open</span>
    </header>

    <p v-if="error" role="alert" :class="notice">{{ error }}</p>
    <ul v-else-if="loading" class="grid gap-3" aria-busy="true"><li v-for="n in 3" :key="n" class="h-20 animate-pulse rounded-2xl bg-white/5" /></ul>
    <div v-else-if="data && !data.length" class="rounded-2xl border border-edge bg-[#19191b] p-8 text-center">
      <span class="mx-auto grid size-10 place-items-center rounded-xl border border-gold/35 bg-gold/10 text-gold"><Glyph name="inbox" /></span>
      <h2 class="mt-4 text-lg font-bold">Nothing to review</h2><p class="mx-auto mt-1 max-w-md text-sm text-muted">When someone asks in their app to delete their account, the request lands here for you to approve or decline.</p>
    </div>
    <ul v-else class="grid gap-3">
      <li v-for="r in data" :key="r.id" class="flex min-w-0 flex-wrap items-center justify-between gap-3 rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5">
        <div class="flex min-w-0 flex-1 items-center gap-3">
          <span class="grid size-10 shrink-0 place-items-center rounded-lg border border-[#534522] bg-[#302819] text-sm font-bold text-gold" aria-hidden="true">{{ initials(r.personName) }}</span>
          <div class="min-w-0"><div class="flex flex-wrap items-center gap-2"><h2 class="font-bold wrap-break-word">{{ r.personName }}</h2><span class="rounded-full border border-edge bg-canvas px-2.5 py-1 text-xs font-semibold text-muted">{{ label(r.role) }}</span></div><p v-if="r.reason" class="mt-1 text-sm wrap-break-word text-muted">“{{ r.reason }}”</p></div>
        </div>
        <div v-if="editable()" class="flex flex-wrap gap-2"><button type="button" :class="button" @click="formError = ''; target = { r, status: 'ignored' }">Keep account</button><button type="button" :class="primary" @click="formError = ''; target = { r, status: 'done' }"><Glyph name="trash" />Approve deletion</button></div>
      </li>
    </ul>

    <Dialog v-if="target" :title="target.status === 'done' ? 'Approve deletion?' : 'Keep this account?'" @close="target = null">
      <div class="space-y-4">
        <p v-if="target.status === 'done'" class="text-sm text-muted">{{ target.r.personName }} will be {{ target.r.role === 'member' ? 'archived and signed out' : 'switched off' }}. This can be undone from their profile only for members.</p>
        <p v-else class="text-sm text-muted">The request is closed and {{ target.r.personName }} keeps their account.</p>
        <p v-if="formError" role="alert" :class="notice">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="button" :class="button" @click="target = null">Cancel</button><button type="button" :class="primary" :disabled="busy" @click="resolve">{{ target.status === 'done' ? 'Approve' : 'Keep account' }}</button></div>
      </div>
    </Dialog>
  </div>
</template>
