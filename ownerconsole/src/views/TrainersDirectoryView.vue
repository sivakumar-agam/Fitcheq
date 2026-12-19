<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterLink } from 'vue-router'
import Dialog from '../figma/Dialog.vue'
import Icon from '../figma/Icon.vue'
import { notify } from '../figma/notice'
import { button, primary } from '../figma/tokens'
import TrainerField from '../figma/trainer-field.vue'
import TrainerForm from '../figma/trainer-form.vue'
import TrainerGroup from '../figma/trainer-group.vue'
import { OTHER_ROLES, ROLE_LABEL, SEND_EXTRA_FIELDS, certificationOf, experienceOf, hoursOf, phoneLabel, profilePayload, specialtyOf } from '../figma/trainer-model'
import TrainerOnboarding from '../figma/trainer-onboarding.vue'
import { avatar, errorNotice, fieldClass, formOf, onboardingInput, skeleton } from '../figma/trainer-ui'
import { api, can } from '../lib/api'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/staff'), { fresh: true })
const editable = () => can.manageStaff() && can.writable()
const trainers = computed(() => (data.value ?? []).filter((s) => s.role === 'trainer' && s.active))
const others = computed(() => (data.value ?? []).filter((s) => s.role !== 'trainer' || !s.active))
const query = ref('')
const results = computed(() => {
  const term = query.value.trim().toLowerCase()
  const digits = term.replace(/\D/g, '')
  return trainers.value.filter((p) => `${p.name} ${specialtyOf(p)}`.toLowerCase().includes(term) || (digits && /^[+\d\s()-]+$/.test(term) && p.phone.replace(/\D/g, '').includes(digits)))
})
const overview = computed(() => [
  { label: 'Trainer profiles', value: trainers.value.length, icon: 'users' as const },
  { label: 'Assigned clients', value: trainers.value.reduce((t, p) => t + (p.clients ?? 0), 0), icon: 'check' as const },
  { label: 'Trainers with floor hours', value: trainers.value.filter((p) => hoursOf(p)).length, icon: 'clock' as const },
])
const trainerGrid = '@3xl:grid-cols-[minmax(0,1.45fr)_minmax(0,1fr)_minmax(0,.85fr)_auto]'

type Modal = { kind: 'add' } | { kind: 'add-other' } | { kind: 'edit'; row: any } | { kind: 'edit-other'; row: any } | { kind: 'remove'; row: any } | { kind: 'invite'; link: string; name: string; hasLogin: boolean }
const modal = ref<Modal | null>(null)
const { busy, error: formError, run } = useAction()
const newName = ref('')
const newSpecialty = ref('')
const copied = ref(false)
function show(next: Modal | null) { formError.value = ''; newName.value = ''; newSpecialty.value = ''; copied.value = false; modal.value = next }

const val = (data: FormData, key: string) => String(data.get(key) ?? '').trim()
const blank = (v: string) => v || undefined
async function addStaff(form: FormData, role: string) {
  const name = val(form, 'name')
  if (!name) return
  const phone = val(form, 'mobile').replace(/\D/g, '')
  const body: Record<string, unknown> = { name, phone, email: blank(val(form, 'email')), role, ...(role === 'trainer' ? { ...profilePayload(form, true) } : { bio: blank(val(form, 'bio')) }) }
  if (role === 'trainer') { if (!body.speciality) delete body.speciality; if (!body.bio) delete body.bio }
  let created: any
  if (await run(async () => { created = await api('/staff', { body }) })) {
    await reload()
    notify(`${name} was added.`)
    show({ kind: 'invite', link: created?.inviteToken ? `${location.origin}/invite/${created.inviteToken}` : '', name, hasLogin: !created?.inviteToken })
  }
}
async function saveTrainer(form: FormData, row: any) {
  const name = val(form, 'name')
  if (!name) return
  if (await run(() => api(`/staff/${row.id}`, { method: 'PATCH', body: { name, ...profilePayload(form) } }))) {
    await reload()
    notify(`${name} was updated.`)
    show(null)
  }
}
async function saveOther(form: FormData, row: any) {
  const body: Record<string, unknown> = { name: val(form, 'name'), speciality: val(form, 'specialty'), bio: val(form, 'bio'), active: form.get('active') === 'on' }
  if (val(form, 'email')) body.email = val(form, 'email')
  if (await run(() => api(`/staff/${row.id}`, { method: 'PATCH', body }))) {
    await reload()
    notify(`${row.name} was updated.`)
    show(null)
  }
}
async function removeTrainer(row: any) {
  if (await run(() => api(`/staff/${row.id}`, { method: 'PATCH', body: { active: false } }))) {
    await reload()
    notify(`${row.name} was removed. Their clients stay, unassigned.`)
    show(null)
  }
}
async function newInvite(row: any) {
  let token = ''
  if (await run(async () => { token = (await api(`/staff/${row.id}/invite`, { method: 'POST' })).inviteToken ?? '' })) show({ kind: 'invite', link: token ? `${location.origin}/invite/${token}` : '', name: row.name, hasLogin: !token })
  else notify(formError.value)
}
async function copy(link: string) {
  try { await navigator.clipboard.writeText(link); copied.value = true; notify('Invite link copied'); setTimeout(() => (copied.value = false), 2000) } catch { notify('Select the link and copy it by hand.') }
}
</script>

<template>
  <div class="@container space-y-5 pb-4">
    <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7">
      <svg aria-hidden="true" viewBox="0 0 410 140" class="pointer-events-none absolute right-0 -bottom-10 -z-10 w-[390px] text-gold/20" fill="none" stroke="currentColor">
        <path v-for="y in [0, 21, 42, 63]" :key="y" :transform="`translate(0 ${y})`" d="M0 86h102l49-51h101l42-32h116" />
      </svg>
      <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="star" :size="17" />Your coaching team</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Trainers</h1><p class="mt-2 text-sm leading-6 text-muted">Manage trainer profiles and find contact details, certifications, and floor hours.</p></div>
      <button v-if="editable()" type="button" :class="primary" @click="show({ kind: 'add' })"><Icon name="plus" />Add trainer</button>
    </header>

    <p v-if="error" role="alert" :class="errorNotice">{{ error }}</p>
    <div v-else-if="loading && !data" class="grid items-start gap-4 @6xl:grid-cols-[minmax(0,1fr)_17rem]"><div :class="`${skeleton} h-80`" /><div :class="`${skeleton} h-56`" /></div>
    <template v-else-if="data">
      <div class="grid items-start gap-4 @6xl:grid-cols-[minmax(0,1fr)_17rem]">
        <section class="@container min-w-0 rounded-2xl border border-edge bg-[#19191b] shadow-business-card" aria-labelledby="trainer-directory">
          <header class="flex flex-wrap items-center justify-between gap-3 border-b border-edge px-4 py-4 sm:px-5">
            <div><h2 id="trainer-directory" class="text-lg font-bold tracking-tight">Trainer directory</h2><p role="status" class="mt-0.5 text-sm text-muted">{{ results.length }} of {{ trainers.length }} {{ trainers.length === 1 ? 'trainer' : 'trainers' }} shown</p></div>
            <label class="flex min-h-11 w-full items-center gap-2 rounded-lg border border-edge bg-canvas px-3 text-gold focus-within:ring-2 focus-within:ring-gold sm:w-[280px]"><Icon name="search" :size="17" /><span class="sr-only">Search trainers by name, specialty, or phone</span><input v-model="query" type="search" placeholder="Search trainers" class="min-w-0 flex-1 bg-transparent text-sm text-ink placeholder:text-muted focus-visible:outline-none" /></label>
          </header>
          <div aria-hidden="true" :class="`hidden gap-4 border-b border-edge bg-panel px-5 py-3 text-sm font-semibold text-muted @3xl:grid ${trainerGrid}`"><span>Trainer &amp; contact</span><span>Experience &amp; certification</span><span>Floor hours &amp; clients</span><span class="w-18" /></div>
          <ul v-if="results.length" class="divide-y divide-edge">
            <li v-for="p in results" :key="p.id" :class="`grid grid-cols-[minmax(0,1fr)_auto] items-center gap-3 px-4 py-4 hover:bg-[#202022] sm:px-5 @3xl:gap-4 ${trainerGrid}`">
              <div class="flex min-w-0 items-start gap-3">
                <span aria-hidden="true" class="grid size-11 shrink-0 place-items-center rounded-xl border border-[#534522] bg-[#302819] text-sm font-bold text-gold">{{ avatar(p.name) }}</span>
                <div class="min-w-0 break-words"><h3 class="text-base font-bold">{{ p.name }}</h3><p class="mt-0.5 text-sm text-muted">{{ specialtyOf(p) || 'Specialty not set' }}</p>
                  <p v-if="p.bio" class="mt-1 text-sm leading-5 text-muted">{{ p.bio }}</p>
                  <a v-if="p.phone" :href="`tel:${p.phone.replace(/\s/g, '')}`" :aria-label="`Call ${p.name} at ${phoneLabel(p.phone)}`" class="inline-flex min-h-11 max-w-full items-center gap-1.5 rounded-md text-sm font-semibold text-gold hover:underline"><Icon name="phone" :size="15" /><span class="min-w-0">{{ phoneLabel(p.phone) }}</span></a>
                  <p v-else class="mt-1 text-sm text-muted">No mobile number</p>
                </div>
              </div>
              <dl class="col-span-2 grid grid-cols-2 gap-3 @3xl:contents">
                <div class="min-w-0 break-words text-sm"><dt class="font-semibold text-ink">{{ experienceOf(p) === '' ? 'Experience not set' : `${experienceOf(p)} ${experienceOf(p) === '1' ? 'year' : 'years'} of experience` }}</dt><dd class="mt-1 text-muted">{{ certificationOf(p) || 'No certification listed' }}</dd></div>
                <div class="min-w-0 break-words text-sm"><dt class="flex items-start gap-1.5 font-semibold text-ink"><span class="mt-0.5 text-gold"><Icon name="clock" :size="15" /></span>{{ hoursOf(p) || 'Hours not set' }}</dt><dd class="mt-1 text-muted">{{ p.clients }} {{ p.clients === 1 ? 'client' : 'clients' }}</dd></div>
              </dl>
              <button v-if="editable()" type="button" :class="`${button} col-start-2 row-start-1 w-18 @3xl:col-start-4`" :aria-label="`Edit ${p.name}`" @click="show({ kind: 'edit', row: p })">Edit</button>
            </li>
          </ul>
          <div v-else class="p-8 text-center"><p class="font-semibold">{{ query ? 'No matching trainers' : 'No trainers yet' }}</p><p class="mt-1 text-sm text-muted">{{ query ? 'Try another name, specialty, or phone number.' : 'Add a trainer to start building your directory.' }}</p><button v-if="query || editable()" type="button" :class="`${button} mt-3`" @click="query ? (query = '') : show({ kind: 'add' })">{{ query ? 'Clear search' : 'Add trainer' }}</button></div>
        </section>
        <aside class="rounded-2xl border border-edge bg-[#19191b] p-4 shadow-business-card sm:p-5" aria-labelledby="team-overview">
          <h2 id="team-overview" class="text-base font-bold tracking-tight">Team at a glance</h2>
          <dl class="mt-2 divide-y divide-edge"><div v-for="m in overview" :key="m.label" class="flex min-h-11 items-center gap-2.5 py-2 text-sm"><dt class="flex flex-1 items-center gap-2 text-muted"><span class="text-gold"><Icon :name="m.icon" :size="16" /></span>{{ m.label }}</dt><dd class="text-lg font-bold tabular-nums">{{ m.value }}</dd></div></dl>
          <RouterLink v-if="can.seeAllTrainers()" to="/trainer-performance" :class="`${button} mt-4 w-full text-gold`">View trainer performance<Icon name="right" :size="15" /></RouterLink>
        </aside>
      </div>

      <section v-if="others.length || editable()" class="min-w-0 rounded-2xl border border-edge bg-[#19191b] shadow-business-card" aria-labelledby="other-staff">
        <header class="flex flex-wrap items-center justify-between gap-3 border-b border-edge px-4 py-4 sm:px-5">
          <div><h2 id="other-staff" class="text-lg font-bold tracking-tight">Other staff</h2><p class="mt-0.5 text-sm text-muted">Receptionists, accountants, administrators and removed trainers.</p></div>
          <button v-if="editable()" type="button" :class="button" @click="show({ kind: 'add-other' })"><Icon name="plus" :size="16" />Add staff</button>
        </header>
        <ul v-if="others.length" class="divide-y divide-edge">
          <li v-for="s in others" :key="s.id" class="flex flex-wrap items-center justify-between gap-3 px-4 py-3 hover:bg-[#202022] sm:px-5">
            <div class="flex min-w-0 items-center gap-3">
              <span aria-hidden="true" class="grid size-10 shrink-0 place-items-center rounded-xl border border-[#534522] bg-[#302819] text-sm font-bold text-gold">{{ avatar(s.name) }}</span>
              <div class="min-w-0 break-words"><p class="text-sm font-bold">{{ s.name }}</p><p class="text-sm text-muted">{{ phoneLabel(s.phone) }}<template v-if="s.speciality"> · {{ s.speciality }}</template></p></div>
            </div>
            <div class="flex flex-wrap items-center gap-2">
              <span class="rounded-md border border-edge bg-panel px-2 py-1 text-xs font-semibold">{{ ROLE_LABEL[s.role] ?? s.role }}</span>
              <span :class="`rounded-md border px-2 py-1 text-xs font-semibold ${s.active ? 'border-edge bg-panel text-ink' : 'border-[#665323] bg-[#332a17] text-gold'}`">{{ s.active ? 'Active' : 'Removed' }}</span>
              <template v-if="editable()"><button type="button" :class="button" :aria-label="`Edit ${s.name}`" @click="show({ kind: 'edit-other', row: s })">Edit</button><button type="button" :class="button" :aria-label="`New invite link for ${s.name}`" @click="newInvite(s)">New invite link</button></template>
            </div>
          </li>
        </ul>
        <p v-else class="p-6 text-sm text-muted">No other staff yet.</p>
      </section>
    </template>

    <TrainerOnboarding v-if="modal?.kind === 'add'" kind="trainer" description="Set up their contact details and coaching profile." :name="newName" :preview-detail="newSpecialty.trim() || 'Your gym · Trainer'" :busy="busy" :error="formError" footnote="They get an invite link to set a password" aside-title="Sign-in invite" aside-text="After you add them, you get a one-time link to send so they can set a password and sign in with their mobile number." @submit="addStaff($event, 'trainer')" @dismiss="show(null)">
      <TrainerGroup number="01" title="Trainer details" note="Name and mobile number are required.">
        <TrainerField label="Full name (required)"><input v-model="newName" name="name" required pattern=".*\S.*" maxlength="120" placeholder="e.g. Priya Raman" :class="onboardingInput" /></TrainerField>
        <TrainerField label="Mobile number (required)"><input name="mobile" type="tel" inputmode="numeric" required pattern="[0-9]{10}" maxlength="10" title="Enter a 10-digit mobile number" placeholder="10 digits" :class="onboardingInput" /></TrainerField>
        <TrainerField label="Email" wide><input name="email" type="email" maxlength="200" placeholder="Optional" :class="onboardingInput" /></TrainerField>
      </TrainerGroup>
      <TrainerGroup number="02" title="Coaching profile" note="Add their specialty, credentials and floor availability.">
        <TrainerField label="Specialty"><input v-model="newSpecialty" name="specialty" maxlength="120" placeholder="e.g. Strength and mobility" :class="onboardingInput" /></TrainerField>
        <TrainerField label="Experience (years)"><input name="experience" type="number" min="0" max="80" step="1" placeholder="e.g. 5" :disabled="!SEND_EXTRA_FIELDS" :class="`${onboardingInput} disabled:opacity-60`" /></TrainerField>
        <TrainerField label="Certifications"><input name="certification" maxlength="180" placeholder="e.g. ACE CPT" :disabled="!SEND_EXTRA_FIELDS" :class="`${onboardingInput} disabled:opacity-60`" /></TrainerField>
        <TrainerField label="Floor hours"><input name="hours" maxlength="100" placeholder="e.g. 6–10 am, 5–9 pm" :disabled="!SEND_EXTRA_FIELDS" :class="`${onboardingInput} disabled:opacity-60`" /></TrainerField>
        <TrainerField label="Short bio" wide><textarea name="bio" rows="3" maxlength="280" placeholder="Describe their coaching approach or who they work with." :class="`${onboardingInput} resize-y py-2.5`" /></TrainerField>
      </TrainerGroup>
    </TrainerOnboarding>

    <Dialog v-if="modal?.kind === 'edit'" title="Edit trainer" @close="show(null)">
      <TrainerForm :profile="modal.row" :busy="busy" :error="formError" :extra-fields="SEND_EXTRA_FIELDS" @save="saveTrainer($event, (modal as any).row)" @remove="show({ kind: 'remove', row: (modal as any).row })" />
    </Dialog>
    <Dialog v-if="modal?.kind === 'remove'" title="Remove trainer?" @close="show({ kind: 'edit', row: modal.row })">
      <div class="space-y-4"><p class="text-sm text-muted">Remove {{ modal.row.name }} from your gym? Their clients stay, unassigned, and historical reports won’t change.</p>
        <p v-if="formError" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ formError }}</p>
        <div class="flex flex-wrap gap-2"><button type="button" :class="button" @click="show({ kind: 'edit', row: (modal as any).row })">Cancel</button><button type="button" :disabled="busy" :class="`${primary} disabled:opacity-60`" @click="removeTrainer((modal as any).row)">{{ busy ? 'Removing…' : 'Remove trainer' }}</button></div></div>
    </Dialog>

    <Dialog v-if="modal?.kind === 'add-other'" title="Add staff" @close="show(null)">
      <form class="space-y-4" @submit.prevent="addStaff(formOf($event), String(formOf($event).get('role')))">
        <p class="text-sm text-muted">They get a one-time invite link to set a password.</p>
        <label class="block text-sm font-semibold">Full name<input name="name" required pattern=".*\S.*" maxlength="120" :class="fieldClass" /></label>
        <div class="grid gap-3 sm:grid-cols-2">
          <label class="block min-w-0 text-sm font-semibold">Mobile number<input name="mobile" type="tel" inputmode="numeric" required pattern="[0-9]{10}" maxlength="10" placeholder="10 digits" :class="fieldClass" /></label>
          <label class="block min-w-0 text-sm font-semibold">Role<select name="role" :class="fieldClass"><option v-for="r in OTHER_ROLES" :key="r[0]" :value="r[0]">{{ r[1] }}</option></select></label>
        </div>
        <label class="block text-sm font-semibold">Email<input name="email" type="email" maxlength="200" placeholder="Optional" :class="fieldClass" /></label>
        <p v-if="formError" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ formError }}</p>
        <button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`">{{ busy ? 'Adding…' : 'Add staff' }}</button>
      </form>
    </Dialog>
    <Dialog v-if="modal?.kind === 'edit-other'" title="Edit staff" @close="show(null)">
      <form class="space-y-4" @submit.prevent="saveOther(formOf($event), (modal as any).row)">
        <label class="block text-sm font-semibold">Full name<input name="name" required pattern=".*\S.*" maxlength="120" :value="modal.row.name" :class="fieldClass" /></label>
        <label class="block text-sm font-semibold">Email<input name="email" type="email" maxlength="200" :value="modal.row.email ?? ''" :class="fieldClass" /></label>
        <label class="block text-sm font-semibold">Speciality<input name="specialty" maxlength="120" :value="modal.row.speciality ?? ''" :class="fieldClass" /></label>
        <label class="block text-sm font-semibold">About<textarea name="bio" rows="3" maxlength="1000" :value="modal.row.bio ?? ''" :class="`${fieldClass} resize-y py-2.5 text-sm`" /></label>
        <label class="flex min-h-11 cursor-pointer items-center gap-2 text-sm font-semibold"><input type="checkbox" name="active" :checked="modal.row.active" class="size-4 accent-gold" />Works here <span class="font-normal text-muted">Turn off to remove them.</span></label>
        <p v-if="formError" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ formError }}</p>
        <button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`">{{ busy ? 'Saving…' : 'Save changes' }}</button>
      </form>
    </Dialog>
    <Dialog v-if="modal?.kind === 'invite'" title="Invite link" @close="show(null)">
      <div class="space-y-4">
        <template v-if="modal.link">
          <p class="text-sm text-muted">Send this link to {{ modal.name }} so they can set a password and sign in. It is shown only once and works one time.</p>
          <div class="flex flex-wrap items-center gap-2 rounded-lg border border-edge bg-canvas p-3"><code class="min-w-0 flex-1 text-sm break-all text-gold">{{ modal.link }}</code><button type="button" :class="button" @click="copy((modal as any).link)"><Icon :name="copied ? 'check' : 'plus'" :size="16" />{{ copied ? 'Copied' : 'Copy' }}</button></div>
        </template>
        <p v-else class="text-sm text-muted">{{ modal.name }} already has a Fitcheq account, so no link is needed. They can sign in with their existing password.</p>
        <button type="button" :class="primary" @click="show(null)">Done</button>
      </div>
    </Dialog>
  </div>
</template>
