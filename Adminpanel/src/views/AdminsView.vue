<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, session } from '../lib/api'
import { dateTime, label } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const { data: admins, loading, error, reload } = useLoad(() => api<any[]>('/platform/admins'))
const { busy, error: saveError, run } = useAction()
const editing = ref<string | null>(null)
const form = reactive({ name: '', email: '', role: 'support', password: '', active: true })

function open(admin?: any) {
  saveError.value = ''
  Object.assign(form, { name: admin?.name ?? '', email: admin?.email ?? '', role: admin?.role ?? 'support', password: '', active: admin?.active ?? true })
  editing.value = admin?.id ?? 'new'
}

async function save() {
  const ok = await run(() =>
    editing.value === 'new'
      ? api('/platform/admins', { body: { name: form.name, email: form.email, role: form.role, password: form.password } })
      : api(`/platform/admins/${editing.value}`, {
          method: 'PATCH',
          body: { name: form.name, role: form.role, active: form.active, ...(form.password ? { password: form.password } : {}) },
        }),
  )
  if (ok) {
    editing.value = null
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
  <div class="page-head">
    <div>
      <h1>Admin users</h1>
      <p class="muted">People who can sign in to this panel.</p>
    </div>
    <button class="btn primary" @click="open()">Add admin</button>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <div class="card flush">
    <p v-if="loading" class="empty">Loading…</p>
    <div v-else class="table-wrap">
      <table>
        <thead><tr><th>Name</th><th>Role</th><th>Status</th><th>Last sign-in</th><th></th></tr></thead>
        <tbody>
          <tr v-for="admin in admins" :key="admin.id">
            <td><b>{{ admin.name }}</b> <span v-if="admin.id === session.admin?.id" class="muted small">(you)</span><div class="muted small">{{ admin.email }}</div></td>
            <td>{{ label(admin.role) }}</td>
            <td><StatusBadge :status="admin.active ? 'active' : 'suspended'" /></td>
            <td class="muted nowrap">{{ admin.lastLoginAt ? dateTime(admin.lastLoginAt) : 'Never' }}</td>
            <td class="right"><button class="btn sm" @click="open(admin)">Edit</button></td>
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
    <label class="field">
      <span>{{ editing === 'new' ? 'Password' : 'New password' }}</span>
      <input v-model="form.password" class="input" type="password" autocomplete="new-password" minlength="10" :required="editing === 'new'" />
      <small>{{ editing === 'new' ? 'At least 10 characters. Share it with them privately; they can change it later.' : 'Leave empty to keep the current password.' }}</small>
    </label>
    <label v-if="editing !== 'new'" class="check"><input v-model="form.active" type="checkbox" /><span><b>Can sign in</b><br /><span class="muted small">Turn off to remove access at once.</span></span></label>
  </AppDialog>
</template>
