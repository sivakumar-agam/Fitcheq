<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/facilities'))
const editing = ref<string | null>(null)
const removing = ref<any>(null)
const form = reactive({ name: '', status: 'working', notes: '' })
const { busy, error: formError, run } = useAction()
const editable = () => can.manageStaff() && can.writable()
const repair = computed(() => (data.value ?? []).filter((f) => f.status !== 'working').length)

function open(f?: any) {
  formError.value = ''
  Object.assign(form, f ? { name: f.name, status: f.status, notes: f.notes ?? '' } : { name: '', status: 'working', notes: '' })
  editing.value = f?.id ?? 'new'
}
async function save() {
  const body = { name: form.name, status: form.status, notes: form.notes || undefined }
  const adding = editing.value === 'new'
  if (await run(() => (adding ? api('/facilities', { body }) : api(`/facilities/${editing.value}`, { method: 'PATCH', body })))) {
    editing.value = null
    toast(adding ? 'Facility added' : 'Facility updated')
    await reload()
  }
}
async function remove() {
  if (await run(() => api(`/facilities/${removing.value.id}`, { method: 'DELETE' }))) {
    removing.value = null
    toast('Facility deleted')
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Facilities" eyebrow="Management" icon="facility" description="Equipment and areas your members can use, and which ones are working.">
    <template v-if="data?.length" #badges>
      <span class="badge success">{{ data.length - repair }} working</span><span v-if="repair" class="badge warning">{{ repair }} under repair</span>
    </template>
    <template v-if="editable()" #actions><button class="btn primary" type="button" @click="open()"><Icon name="plus" :size="16" />Add facility</button></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="list" :rows="4" />
  <div v-else class="card flush">
    <EmptyState v-if="data && !data.length" icon="facility" title="No facilities listed yet" text="List your equipment and areas (cardio floor, steam room, lockers) so members know what is available.">
      <button v-if="editable()" class="btn primary" type="button" @click="open()"><Icon name="plus" :size="16" />Add the first one</button>
    </EmptyState>
    <div v-for="f in data" :key="f.id" class="list-row">
      <div class="list-main">
        <span class="itile sm" :class="f.status === 'working' ? 'success' : 'warning'"><Icon :name="f.status === 'working' ? 'dumbbell' : 'wrench'" :size="16" /></span>
        <div><b>{{ f.name }}</b><div v-if="f.notes" class="muted small">{{ f.notes }}</div></div>
      </div>
      <div class="row" style="gap: 8px">
        <span class="badge" :class="f.status === 'working' ? 'success' : 'warning'">{{ f.status === 'working' ? 'Working' : 'Under repair' }}</span>
        <template v-if="editable()"><button class="btn sm" type="button" @click="open(f)"><Icon name="edit" :size="14" />Edit</button><button class="btn ghost sm" type="button" @click="removing = f"><Icon name="trash" :size="14" />Delete</button></template>
      </div>
    </div>
  </div>
  <AppDialog v-if="editing" open :title="editing === 'new' ? 'Add facility' : 'Edit facility'" confirm-label="Save" :busy="busy" :error="formError" @close="editing = null" @confirm="save">
    <label class="field"><span>Name</span><input v-model="form.name" class="input" required maxlength="120" placeholder="Cardio floor, steam room…" /></label>
    <label class="field"><span>Status</span><select v-model="form.status" class="input"><option value="working">Working</option><option value="under_repair">Under repair</option></select></label>
    <label class="field"><span>Notes</span><input v-model="form.notes" class="input" maxlength="500" placeholder="Anything members should know" /></label>
  </AppDialog>
  <AppDialog v-if="removing" open title="Delete facility?" confirm-label="Delete" danger :busy="busy" :error="formError" @close="removing = null" @confirm="remove">
    <p>{{ removing.name }} will be removed from your members' app.</p>
  </AppDialog>
</template>
