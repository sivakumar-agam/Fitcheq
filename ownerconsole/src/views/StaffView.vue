<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon, { type IconName } from '../components/Icon.vue'
import InviteLink from '../components/InviteLink.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { label } from '../lib/format'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/staff'))
const editable = () => can.manageStaff() && can.writable()
const dialog = ref<'add' | 'edit' | null>(null)
const editing = ref<any>(null)
const invite = ref('')
const created = ref(false)
const { busy, error: formError, run } = useAction()
const form = reactive({ name: '', phone: '', email: '', role: 'trainer', speciality: '', bio: '', active: true })
const ROLES = [['trainer', 'Trainer'], ['receptionist', 'Receptionist'], ['accountant', 'Accountant'], ['admin', 'Administrator']]
const ROLE_ICON: Record<string, IconName> = { owner: 'shield', admin: 'shield', trainer: 'dumbbell', receptionist: 'phone', accountant: 'rupee' }
const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()

function open(kind: 'add' | 'edit', row?: any) {
  formError.value = ''
  created.value = false
  invite.value = ''
  editing.value = row ?? null
  Object.assign(form, row ? { name: row.name, phone: row.phone, email: row.email ?? '', role: row.role, speciality: row.speciality ?? '', bio: row.bio ?? '', active: row.active } : { name: '', phone: '', email: '', role: 'trainer', speciality: '', bio: '', active: true })
  dialog.value = kind
}
async function save() {
  const blank = (v: string) => v.trim() || undefined
  const ok = await run(async () => {
    if (dialog.value === 'add') {
      const r = await api('/staff', { body: { name: form.name, phone: form.phone, email: blank(form.email), role: form.role, speciality: blank(form.speciality), bio: blank(form.bio) } })
      invite.value = r.inviteToken ?? ''
      created.value = true
    } else {
      await api(`/staff/${editing.value.id}`, { method: 'PATCH', body: { name: form.name, ...(form.email ? { email: form.email } : {}), speciality: form.speciality, bio: form.bio, active: form.active } })
      dialog.value = null
      toast('Staff details updated')
    }
  })
  if (ok) await reload()
}
async function newInvite(row: any) {
  open('edit', row)
  dialog.value = null
  if (await run(async () => (invite.value = (await api(`/staff/${row.id}/invite`, { method: 'POST' })).inviteToken))) created.value = true
  dialog.value = 'add'
  editing.value = row
}
</script>

<template>
  <PageHeader title="Trainers and staff" eyebrow="Management" icon="user" description="Everyone who works at your gym. Trainers can be given clients.">
    <template v-if="editable()" #actions><button class="btn primary" type="button" @click="open('add')"><Icon name="user-plus" :size="16" />Add staff</button></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="table" :rows="4" />
  <div v-else class="card flush">
    <EmptyState v-if="data && !data.length" icon="user" title="No staff yet" text="Add your first trainer. They get a link to set a password, then they can plan meals and workouts for their clients.">
      <button v-if="editable()" class="btn primary" type="button" @click="open('add')"><Icon name="user-plus" :size="16" />Add a trainer</button>
    </EmptyState>
    <div v-else class="table-wrap"><table>
      <thead><tr><th>Name</th><th>Role</th><th>Clients</th><th>Status</th><th><span class="sr-only">Actions</span></th></tr></thead>
      <tbody><tr v-for="s in data" :key="s.id">
        <td><div class="cell-main"><span class="ini">{{ initials(s.name) }}</span><div><b>{{ s.name }}</b><div class="muted small num">{{ s.phone }}</div><div v-if="s.speciality" class="muted small">{{ s.speciality }}</div></div></div></td>
        <td><span class="chip"><Icon :name="ROLE_ICON[s.role] ?? 'user'" :size="13" />{{ label(s.role) }}</span></td>
        <td class="num">{{ s.role === 'trainer' ? s.clients : '–' }}</td>
        <td><span class="badge" :class="s.active ? 'success' : ''">{{ s.active ? 'Active' : 'Removed' }}</span></td>
        <td class="right nowrap"><span v-if="editable()" class="row-actions"><button class="btn sm" type="button" @click="open('edit', s)"><Icon name="edit" :size="14" />Edit</button><button class="btn sm ghost" type="button" @click="newInvite(s)"><Icon name="link" :size="14" />New invite link</button></span></td>
      </tr></tbody>
    </table></div>
  </div>

  <AppDialog v-if="dialog" open :title="created ? 'Invite link' : dialog === 'add' ? 'Add staff' : 'Edit staff'" :confirm-label="created ? undefined : 'Save'" :busy="busy" :error="formError" @close="dialog = null" @confirm="save">
    <template v-if="created">
      <p class="notice success with-icon"><Icon name="check" :size="16" /><span>{{ editing ? 'New link created.' : 'Added.' }}</span></p>
      <template v-if="invite"><p>Send this link so they can set a password and sign in.</p><InviteLink :token="invite" /></template>
      <p v-else class="muted">They already have a Fitcheq account, so no link is needed. They can sign in with their existing password.</p>
    </template>
    <div v-else class="form-grid">
      <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
      <label class="field"><span>Mobile number</span><input v-model="form.phone" class="input" required inputmode="tel" placeholder="10-digit mobile" :disabled="dialog === 'edit'" /></label>
      <label class="field"><span>Email</span><input v-model="form.email" class="input" type="email" /></label>
      <label class="field"><span>Role</span><select v-model="form.role" class="input" :disabled="dialog === 'edit'"><option v-for="r in ROLES" :key="r[0]" :value="r[0]">{{ r[1] }}</option></select></label>
      <label class="field wide"><span>Speciality</span><input v-model="form.speciality" class="input" maxlength="120" placeholder="Strength, weight loss…" /></label>
      <label class="field wide"><span>About</span><textarea v-model="form.bio" class="input" maxlength="1000" placeholder="A line or two members will see on the trainer's profile"></textarea></label>
      <label v-if="dialog === 'edit'" class="check wide"><input v-model="form.active" type="checkbox" /><span><b>Works here</b><br /><span class="muted small">Turn off to remove them. A removed trainer's clients stay, unassigned.</span></span></label>
    </div>
  </AppDialog>
</template>
