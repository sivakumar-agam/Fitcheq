<script setup lang="ts">
import { computed, ref } from 'vue'
import Dialog from '../figma/Dialog.vue'
import { notify } from '../figma/notice'
import { button, primary, field } from '../figma/tokens'
import { api, errorText, session } from '../lib/api'
import { label } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const secondary = 'inline-flex min-h-11 items-center justify-center rounded-lg border border-edge bg-canvas px-4 text-sm font-semibold text-ink hover:border-gold disabled:cursor-not-allowed'
type Profile = { displayName: string; jobTitle: string; contactEmail: string; mobile: string; role: string; gymName: string }
const { data, loading, error, reload } = useLoad(() => api<Profile>('/account/profile'), { fresh: true })
const fields = [
  { name: 'displayName', label: 'Full name', placeholder: 'Enter your full name', autocomplete: 'name', type: 'text', maxlength: 100 },
  { name: 'jobTitle', label: 'Job title', placeholder: 'e.g. Gym manager', autocomplete: 'organization-title', type: 'text', maxlength: 80 },
  { name: 'contactEmail', label: 'Contact email', placeholder: 'e.g. you@example.com', autocomplete: 'email', type: 'email', maxlength: 254 },
] as const
const initials = computed(() => (data.value?.displayName ?? '').trim().split(/\s+/).filter(Boolean).slice(0, 2).map((p) => Array.from(p)[0]).join('').toLocaleUpperCase() || 'P')

const editing = ref(false)
const form = ref({ displayName: '', jobTitle: '', contactEmail: '' })
const saving = ref(false)
const saveError = ref('')
function edit() {
  const p = data.value
  form.value = { displayName: p?.displayName ?? '', jobTitle: p?.jobTitle ?? '', contactEmail: p?.contactEmail ?? '' }
  saveError.value = ''
  editing.value = true
}
async function saveProfile() {
  if (saving.value) return
  saving.value = true
  saveError.value = ''
  try {
    const updated = await api<Profile>('/account/profile', { method: 'PATCH', body: { ...form.value, displayName: form.value.displayName.trim() } })
    data.value = updated
    if (session.me) session.me.name = updated.displayName
    editing.value = false
    notify('Profile saved.')
  } catch (e) {
    saveError.value = errorText(e)
  } finally {
    saving.value = false
  }
}

const changing = ref(false)
const current = ref('')
const next = ref('')
const again = ref('')
const busy = ref(false)
const pwError = ref('')
function open() { current.value = next.value = again.value = ''; pwError.value = ''; changing.value = true }
async function save() {
  if (busy.value) return
  pwError.value = ''
  if (next.value !== again.value) { pwError.value = 'The two new passwords do not match.'; return }
  busy.value = true
  try {
    await api('/auth/password', { body: { currentPassword: current.value, newPassword: next.value } })
    changing.value = false
    notify('Password changed.')
  } catch (e) {
    pwError.value = errorText(e)
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="mx-auto max-w-6xl space-y-5">
    <header class="rounded-2xl border border-edge bg-linear-to-r from-[#302717] via-[#22201c] to-panel p-5 shadow-business-header sm:p-7">
      <p class="text-sm font-semibold text-gold">Account settings</p>
      <h1 class="mt-1 text-3xl font-extrabold tracking-tight sm:text-4xl">My profile</h1>
      <p class="mt-2 text-sm text-muted">Manage your personal details for the Fitcheq workspace.</p>
    </header>
    <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }} <button type="button" class="font-semibold text-gold hover:underline" @click="reload">Try again</button></p>
    <div v-else-if="loading || !data" class="h-64 animate-pulse rounded-2xl bg-white/5" aria-busy="true" />
    <div v-else class="grid items-start gap-5 lg:grid-cols-[minmax(0,1fr)_16rem]">
      <section class="min-w-0 rounded-2xl border border-edge bg-panel" aria-labelledby="profile-details">
        <div class="flex flex-wrap items-center justify-between gap-3 border-b border-edge px-5 py-4 sm:px-6">
          <div><h2 id="profile-details" class="text-lg font-bold">Personal details</h2><p class="mt-1 text-sm text-muted">Your name, job title, and contact information.</p></div>
          <button v-if="!editing" type="button" :class="secondary" @click="edit">Edit profile</button>
        </div>
        <form v-if="editing" @submit.prevent="saveProfile">
          <fieldset :disabled="saving" class="grid min-w-0 gap-4 p-5 sm:grid-cols-2 sm:p-6">
            <label v-for="f in fields" :key="f.name" class="block min-w-0 text-sm font-medium">{{ f.label }}{{ f.name === 'displayName' ? ' (required)' : ' (optional)' }}
              <input v-model="form[f.name]" :class="field" :name="f.name" :type="f.type" :placeholder="f.placeholder" :autocomplete="f.autocomplete" :maxlength="f.maxlength" :required="f.name === 'displayName'" />
            </label>
          </fieldset>
          <p v-if="saveError" role="alert" class="px-5 pb-4 text-sm text-gold sm:px-6">{{ saveError }}</p>
          <footer class="flex flex-wrap justify-end gap-2 border-t border-edge px-5 py-4 sm:px-6">
            <button type="button" :class="secondary" :disabled="saving" @click="editing = false">Cancel</button>
            <button type="submit" :class="primary" :disabled="saving">{{ saving ? 'Saving…' : 'Save changes' }}</button>
          </footer>
        </form>
        <dl v-else class="grid gap-4 p-5 sm:grid-cols-2 sm:p-6">
          <div v-for="f in fields" :key="f.name" class="min-w-0 rounded-xl border border-edge bg-canvas p-3"><dt class="text-sm text-muted">{{ f.label }}</dt><dd class="mt-1 text-sm font-semibold wrap-break-word">{{ data[f.name] || 'Not set' }}</dd></div>
        </dl>
        <div class="flex flex-wrap items-center justify-between gap-3 border-t border-edge px-5 py-4 sm:px-6">
          <div><h2 class="text-sm font-bold">Password</h2><p class="mt-0.5 text-sm text-muted">Change the password you sign in with.</p></div>
          <button type="button" :class="secondary" @click="open">Change password</button>
        </div>
      </section>
      <aside class="space-y-4" aria-label="Account summary">
        <div class="rounded-xl border border-[#51442d] bg-linear-to-br from-[#2d2619] to-[#1e1c1a] p-4">
          <p class="text-sm font-semibold text-gold">Workspace account</p>
          <span aria-hidden="true" class="mt-4 grid size-12 place-items-center rounded-xl border border-[#67542c] bg-[#3a301c] font-bold text-gold">{{ initials }}</span>
          <p class="mt-3 font-bold wrap-break-word">{{ data.displayName || 'Workspace staff' }}</p>
          <p class="mt-1 text-sm wrap-break-word text-muted">{{ data.jobTitle || `${data.gymName} · ${label(data.role)}` }}</p>
        </div>
        <div class="rounded-xl border border-edge bg-panel p-4">
          <h2 class="text-sm font-bold">Sign-in mobile number</h2>
          <p class="mt-2 text-sm font-semibold wrap-break-word">{{ data.mobile || 'Not set' }}</p>
          <p class="mt-2 text-sm text-muted">This number cannot be changed here.</p>
        </div>
      </aside>
    </div>
    <Dialog v-if="changing" title="Change password" @close="changing = false">
      <form class="space-y-4" @submit.prevent="save">
        <label class="block text-sm font-medium">Current password<input v-model="current" :class="field" type="password" autocomplete="current-password" required maxlength="200" /></label>
        <label class="block text-sm font-medium">New password<input v-model="next" :class="field" type="password" autocomplete="new-password" required minlength="8" maxlength="200" /><span class="mt-1 block text-sm text-muted">At least 8 characters.</span></label>
        <label class="block text-sm font-medium">Confirm new password<input v-model="again" :class="field" type="password" autocomplete="new-password" required maxlength="200" /></label>
        <p v-if="pwError" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ pwError }}</p>
        <div class="flex flex-wrap justify-end gap-2"><button type="button" :class="button" :disabled="busy" @click="changing = false">Cancel</button><button type="submit" :class="primary" :disabled="busy">{{ busy ? 'Saving…' : 'Save password' }}</button></div>
      </form>
    </Dialog>
  </div>
</template>
