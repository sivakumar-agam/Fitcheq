<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import PasswordField from '../components/PasswordField.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, session } from '../lib/api'
import { dateTime, label } from '../lib/format'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data: admins, loading, error, reload } = useLoad(() => api<any[]>('/platform/admins'))
const { busy, error: saveError, run } = useAction()
const editing = ref<string | null>(null)
const form = reactive({ name: '', email: '', role: 'support', password: '', active: true })
const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()

function open(admin?: any) {
  saveError.value = ''
  Object.assign(form, { name: admin?.name ?? '', email: admin?.email ?? '', role: admin?.role ?? 'support', password: '', active: admin?.active ?? true })
  editing.value = admin?.id ?? 'new'
}

async function save() {
  const adding = editing.value === 'new'
  const ok = await run(() =>
    adding
      ? api('/platform/admins', { body: { name: form.name, email: form.email, role: form.role, password: form.password } })
      : api(`/platform/admins/${editing.value}`, {
          method: 'PATCH',
          body: { name: form.name, role: form.role, active: form.active, ...(form.password ? { password: form.password } : {}) },
        }),
  )
  if (ok) {
    editing.value = null
    form.password = ''
    toast(adding ? 'Admin added' : 'Admin updated')
    await reload()
  }
}

const ROLES = [
  ['super_admin', 'Super admin', 'Everything, including plans, settings and admin users.'],
  ['support', 'Support', 'Onboards and manages gyms. Cannot touch billing or settings.'],
  ['finance', 'Finance', 'Subscriptions, invoices and payments. Cannot onboard or suspend gyms.'],
]
</script>

<template>
  <PageHeader title="Admin users" eyebrow="Configuration" icon="shield" description="People who can sign in to this panel.">
    <template #actions><button class="btn primary" type="button" @click="open()"><Icon name="user-plus" :size="16" />Add admin</button></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="table" :rows="3" />
  <div v-else class="card flush">
    <EmptyState v-if="admins && !admins.length" icon="shield" title="No admin users" text="Add the people who run the platform." />
    <div v-else class="table-wrap">
      <table>
        <thead><tr><th>Name</th><th>Role</th><th>Status</th><th>Last sign-in</th><th><span class="sr-only">Actions</span></th></tr></thead>
        <tbody>
          <tr v-for="admin in admins" :key="admin.id">
            <td><div class="cell-main"><span class="ini">{{ initials(admin.name) }}</span><div><b>{{ admin.name }}</b> <span v-if="admin.id === session.admin?.id" class="chip">You</span><div class="muted small">{{ admin.email }}</div></div></div></td>
            <td><span class="chip"><Icon name="shield" :size="13" />{{ label(admin.role) }}</span></td>
            <td><StatusBadge :status="admin.active ? 'active' : 'suspended'" /></td>
            <td class="muted nowrap">{{ admin.lastLoginAt ? dateTime(admin.lastLoginAt) : 'Never' }}</td>
            <td class="right"><button class="btn sm" type="button" @click="open(admin)"><Icon name="edit" :size="14" />Edit</button></td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>

  <AppDialog v-if="editing" open :title="editing === 'new' ? 'Add admin' : 'Edit admin'" confirm-label="Save" :busy="busy" :error="saveError" @close="editing = null" @confirm="save">
    <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="120" /></label>
    <label class="field"><span>Email</span><input v-model="form.email" class="input" type="email" required :disabled="editing !== 'new'" /></label>
    <div class="field">
      <span>Role</span>
      <label v-for="[value, name, help] in ROLES" :key="value" class="check"><input v-model="form.role" type="radio" :value="value" /><span><b>{{ name }}</b><br /><span class="muted small">{{ help }}</span></span></label>
    </div>
    <PasswordField
      v-model="form.password"
      :label="editing === 'new' ? 'Password' : 'New password'"
      autocomplete="new-password"
      :minlength="10"
      :required="editing === 'new'"
      :hint="editing === 'new' ? 'At least 10 characters. Share it with them privately; they can change it later.' : 'Leave empty to keep the current password. The current one is stored hashed and cannot be shown.'"
    />
    <label v-if="editing !== 'new'" class="check"><input v-model="form.active" type="checkbox" /><span><b>Can sign in</b><br /><span class="muted small">Turn off to remove access at once.</span></span></label>
  </AppDialog>
</template>
