<script setup lang="ts">
import { ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { label } from '../lib/format'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/deletion-requests'))
const target = ref<{ r: any; status: 'done' | 'ignored' } | null>(null)
const { busy, error: formError, run } = useAction()
const editable = () => can.manageStaff() && can.writable()
const initials = (name: string) => name.split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase()
async function resolve() {
  const approved = target.value!.status === 'done'
  if (await run(() => api(`/deletion-requests/${target.value!.r.id}`, { method: 'PATCH', body: { status: target.value!.status } }))) {
    target.value = null
    toast(approved ? 'Deletion approved' : 'Request closed, account kept')
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Deletion requests" eyebrow="Management" icon="user-x" description="People who asked to have their account removed. Approving archives a member, or switches off a staff login. Payment records are kept.">
    <template v-if="data?.length" #badges><span class="badge warning">{{ data.length }} open</span></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="list" :rows="3" />
  <div v-else class="card flush">
    <EmptyState v-if="data && !data.length" icon="inbox" title="Nothing to review" text="When someone asks in their app to delete their account, the request lands here for you to approve or decline." />
    <div v-for="r in data" :key="r.id" class="list-row">
      <div class="list-main">
        <span class="ini">{{ initials(r.personName) }}</span>
        <div><b>{{ r.personName }}</b> <span class="chip">{{ label(r.role) }}</span><div v-if="r.reason" class="muted small">“{{ r.reason }}”</div></div>
      </div>
      <div v-if="editable()" class="row" style="gap: 8px"><button class="btn sm" type="button" @click="target = { r, status: 'ignored' }">Keep account</button><button class="btn danger sm" type="button" @click="target = { r, status: 'done' }"><Icon name="trash" :size="14" />Approve deletion</button></div>
    </div>
  </div>
  <AppDialog v-if="target" open :title="target.status === 'done' ? 'Approve deletion?' : 'Keep this account?'" :confirm-label="target.status === 'done' ? 'Approve' : 'Keep account'" :danger="target.status === 'done'" :busy="busy" :error="formError" @close="target = null" @confirm="resolve">
    <p v-if="target.status === 'done'">{{ target.r.personName }} will be {{ target.r.role === 'member' ? 'archived and signed out' : 'switched off' }}. This can be undone from their profile only for members.</p>
    <p v-else>The request is closed and {{ target.r.personName }} keeps their account.</p>
  </AppDialog>
</template>
