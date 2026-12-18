<script setup lang="ts">
import { ref } from 'vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can, errorText } from '../lib/api'
import { dateTime } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const { data: configs, loading, error } = useLoad(() => api<any[]>('/platform/app-configs'))
const editable = can.managePlatform()
const saving = ref('')
const saved = ref('')
const errors = ref<Record<string, string>>({})
const keyOf = (c: any) => `${c.app}/${c.platform}`

async function save(config: any) {
  const key = keyOf(config)
  saving.value = key
  errors.value[key] = ''
  try {
    const { app, platform, updatedAt, ...body } = config
    Object.assign(config, await api(`/platform/app-configs/${app}/${platform}`, { method: 'PUT', body }))
    saved.value = key
    setTimeout(() => saved.value === key && (saved.value = ''), 2500)
  } catch (e) {
    errors.value[key] = errorText(e)
  } finally {
    saving.value = ''
  }
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Mobile apps</h1>
      <p class="muted">Each app asks the server at start-up whether it must update or wait. The member and trainer apps are controlled separately, per store.</p>
    </div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <p v-else-if="loading" class="muted">Loading…</p>
  <div v-else class="grid c2" style="grid-template-columns: repeat(auto-fit, minmax(380px, 1fr))">
    <form v-for="config in configs" :key="keyOf(config)" class="card stack" @submit.prevent="save(config)">
      <div class="row between">
        <h2 style="font-size: 16px">{{ config.app === 'member' ? 'Member app' : 'Trainer app' }} · {{ config.platform === 'ios' ? 'iOS' : 'Android' }}</h2>
        <StatusBadge :status="config.maintenanceEnabled ? 'suspended' : 'live'" />
      </div>
      <fieldset :disabled="!editable" class="stack" style="border: 0; padding: 0; margin: 0">
        <div class="form-grid" style="grid-template-columns: repeat(3, 1fr)">
          <label class="field"><span>Minimum</span><input v-model="config.minSupportedVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
          <label class="field"><span>Recommended</span><input v-model="config.recommendedVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
          <label class="field"><span>Latest</span><input v-model="config.latestVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
        </div>
        <p class="muted small">Below minimum: the app must update before it can be used. Below recommended: the app suggests updating and can be dismissed.</p>
        <label class="field"><span>Store link</span><input v-model="config.storeUrl" class="input" type="url" placeholder="https://" /></label>
        <label class="field"><span>Update message</span><input v-model="config.updateMessage" class="input" maxlength="300" /></label>
        <label class="field"><span>Release notes</span><textarea v-model="config.releaseNotes" class="input" maxlength="4000"></textarea></label>
        <label class="check"><input v-model="config.maintenanceEnabled" type="checkbox" /><span><b>Maintenance mode</b><br /><span class="muted small">Everyone using this app sees the message below and cannot continue.</span></span></label>
        <label v-if="config.maintenanceEnabled" class="field"><span>Maintenance message</span><input v-model="config.maintenanceMessage" class="input" maxlength="300" required /></label>
      </fieldset>
      <p v-if="errors[keyOf(config)]" class="notice danger">{{ errors[keyOf(config)] }}</p>
      <div class="row between">
        <span class="muted small">Last changed {{ dateTime(config.updatedAt) }}</span>
        <div v-if="editable" class="row"><span v-if="saved === keyOf(config)" class="muted" role="status">Saved</span><button class="btn primary" :disabled="saving === keyOf(config)">Save</button></div>
      </div>
    </form>
  </div>
</template>
