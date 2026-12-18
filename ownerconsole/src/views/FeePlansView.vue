<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import { api, can } from '../lib/api'
import { money } from '../lib/format'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/fee-plans'))
const editable = () => can.manageStaff() && can.writable()
const editing = ref<string | null>(null)
const form = reactive({ name: '', months: 1, priceRupees: 0, active: true })
const { busy, error: formError, run } = useAction()

function open(plan?: any) {
  formError.value = ''
  Object.assign(form, plan ? { name: plan.name, months: plan.months, priceRupees: plan.pricePaise / 100, active: plan.active } : { name: '', months: 1, priceRupees: 0, active: true })
  editing.value = plan?.id ?? 'new'
}
async function save() {
  const body = { name: form.name, months: form.months, pricePaise: Math.round(form.priceRupees * 100), active: form.active }
  if (await run(() => (editing.value === 'new' ? api('/fee-plans', { body }) : api(`/fee-plans/${editing.value}`, { method: 'PATCH', body })))) {
    editing.value = null
    await reload()
  }
}
</script>

<template>
  <div class="page-head">
    <div><h1>Fee plans</h1><p class="muted">What members pay. A payment extends a member's paid-until date by the plan's months.</p></div>
    <button v-if="editable()" class="btn primary" @click="open()">New fee plan</button>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <div class="card flush">
    <p v-if="loading" class="empty">Loading…</p>
    <p v-else-if="data && !data.length" class="empty">No fee plans yet. Add the plans you sell, like Monthly or Quarterly.</p>
    <div v-else class="table-wrap"><table>
      <thead><tr><th>Name</th><th>Length</th><th class="right">Price</th><th>Status</th><th></th></tr></thead>
      <tbody><tr v-for="p in data" :key="p.id">
        <td><b>{{ p.name }}</b></td><td>{{ p.months }} month{{ p.months === 1 ? '' : 's' }}</td><td class="right num">{{ money(p.pricePaise) }}</td>
        <td><span class="badge" :class="p.active ? 'success' : ''">{{ p.active ? 'On sale' : 'Retired' }}</span></td>
        <td class="right"><button v-if="editable()" class="btn sm" @click="open(p)">Edit</button></td>
      </tr></tbody>
    </table></div>
  </div>
  <AppDialog v-if="editing" open :title="editing === 'new' ? 'New fee plan' : 'Edit fee plan'" confirm-label="Save" :busy="busy" :error="formError" @close="editing = null" @confirm="save">
    <div class="form-grid">
      <label class="field wide"><span>Name</span><input v-model="form.name" class="input" required maxlength="80" /></label>
      <label class="field"><span>Months</span><input v-model.number="form.months" class="input" type="number" min="1" max="36" required /></label>
      <label class="field"><span>Price (₹)</span><input v-model.number="form.priceRupees" class="input" type="number" min="0" step="1" required /></label>
      <label class="check wide"><input v-model="form.active" type="checkbox" /><span>On sale<br /><span class="muted small">Retired plans stay on members who have them but cannot be given to new ones.</span></span></label>
    </div>
  </AppDialog>
</template>
