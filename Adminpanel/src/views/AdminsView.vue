<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import PasswordField from '../components/PasswordField.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, session } from '../lib/api'
import { dateTime, label } from '../lib/format'
import { toast } from '../lib/toast'
import { avatar, avatarBox, buttonSm, check, chip, errorNotice, input, labelCls, primary, table, tableWrap, td, th, tr } from '../lib/ui'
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
    <template #actions><button :class="primary" type="button" @click="open()"><Icon name="user-plus" :size="16" />Add admin</button></template>
  </PageHeader>
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="table" :rows="3" />
  <Panel v-else title="Admins">
    <EmptyState v-if="admins && !admins.length" icon="shield" title="No admin users" text="Add the people who run the platform." />
    <div v-else :class="tableWrap">
      <table :class="table">
        <thead><tr><th :class="th">Name</th><th :class="th">Role</th><th :class="th">Status</th><th :class="th">Last sign-in</th><th :class="th"><span class="sr-only">Actions</span></th></tr></thead>
        <tbody>
          <tr v-for="admin in admins" :key="admin.id" :class="tr">
            <td :class="td"><div class="flex items-center gap-3"><span :class="avatarBox">{{ avatar(admin.name) }}</span><div><b>{{ admin.name }}</b> <span v-if="admin.id === session.admin?.id" :class="chip">You</span><div class="text-xs text-muted">{{ admin.email }}</div></div></div></td>
            <td :class="td"><span :class="chip"><Icon name="shield" :size="13" />{{ label(admin.role) }}</span></td>
            <td :class="td"><StatusBadge :status="admin.active ? 'active' : 'suspended'" /></td>
            <td :class="`${td} whitespace-nowrap text-muted`">{{ admin.lastLoginAt ? dateTime(admin.lastLoginAt) : 'Never' }}</td>
            <td :class="`${td} text-right`"><button :class="buttonSm" type="button" @click="open(admin)"><Icon name="edit" :size="14" />Edit</button></td>
          </tr>
        </tbody>
      </table>
    </div>
  </Panel>

  <AppDialog v-if="editing" open :title="editing === 'new' ? 'Add admin' : 'Edit admin'" confirm-label="Save" :busy="busy" :error="saveError" @close="editing = null" @confirm="save">
    <label class="block"><span :class="labelCls">Name</span><input v-model="form.name" :class="`${input} mt-1.5`" required maxlength="120" /></label>
    <label class="block"><span :class="labelCls">Email</span><input v-model="form.email" :class="`${input} mt-1.5`" type="email" required :disabled="editing !== 'new'" /></label>
    <div class="space-y-2">
      <span :class="labelCls">Role</span>
      <label v-for="[value, name, help] in ROLES" :key="value" :class="check"><input v-model="form.role" type="radio" :value="value" class="mt-1" /><span><b>{{ name }}</b><br /><span class="text-xs text-muted">{{ help }}</span></span></label>
    </div>
    <PasswordField
      v-model="form.password"
      :label="editing === 'new' ? 'Password' : 'New password'"
      autocomplete="new-password"
      :minlength="10"
      :required="editing === 'new'"
      :hint="editing === 'new' ? 'At least 10 characters. Share it with them privately; they can change it later.' : 'Leave empty to keep the current password. The current one is stored hashed and cannot be shown.'"
    />
    <label v-if="editing !== 'new'" :class="check"><input v-model="form.active" type="checkbox" class="mt-1" /><span><b>Can sign in</b><br /><span class="text-xs text-muted">Turn off to remove access at once.</span></span></label>
  </AppDialog>
</template>
