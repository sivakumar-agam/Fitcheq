<script setup lang="ts">
import { ref } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can, errorText } from '../lib/api'
import { toast } from '../lib/toast'
import { dateTime } from '../lib/format'
import { useLoad } from '../lib/useLoad'

// Edited in place, so it always loads fresh.
const { data: configs, loading, error } = useLoad(() => api<any[]>('/platform/app-configs'), { fresh: true })
const editable = can.managePlatform()
const saving = ref('')
const errors = ref<Record<string, string>>({})
const keyOf = (c: any) => `${c.app}/${c.platform}`

async function save(config: any) {
  const key = keyOf(config)
  saving.value = key
  errors.value[key] = ''
  try {
    const { app, platform, updatedAt, ...body } = config
    Object.assign(config, await api(`/platform/app-configs/${app}/${platform}`, { method: 'PUT', body }))
    toast(`${app === 'member' ? 'Member' : 'Trainer'} app (${platform === 'ios' ? 'iOS' : 'Android'}) settings saved`)
  } catch (e) {
    errors.value[key] = errorText(e)
  } finally {
    saving.value = ''
  }
}
</script>

<template>
  <PageHeader title="Mobile apps" eyebrow="Configuration" icon="device" description="Each app asks the server at start-up whether it must update or wait. The member and trainer apps are controlled separately, per store." />
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="4" />
  <div v-else-if="configs && !configs.length" class="card flush"><EmptyState icon="device" title="No app configurations" text="App version rules appear here once the apps are registered on the server." /></div>
  <div v-else class="grid c2" style="grid-template-columns: repeat(auto-fit, minmax(min(360px, 100%), 1fr))">
    <form v-for="config in configs" :key="keyOf(config)" class="card stack" @submit.prevent="save(config)">
      <div class="row between" style="flex-wrap: nowrap">
        <h2 class="card-title" style="font-size: 16px"><span class="itile sm" :class="config.app === 'member' ? '' : 'info'"><Icon :name="config.app === 'member' ? 'user' : 'dumbbell'" :size="16" /></span>{{ config.app === 'member' ? 'Member app' : 'Trainer app' }} · {{ config.platform === 'ios' ? 'iOS' : 'Android' }}</h2>
        <StatusBadge :status="config.maintenanceEnabled ? 'suspended' : 'live'" />
      </div>
      <fieldset :disabled="!editable" class="stack plain">
        <div class="versions">
          <label class="field"><span>Minimum</span><input v-model="config.minSupportedVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
          <label class="field"><span>Recommended</span><input v-model="config.recommendedVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
          <label class="field"><span>Latest</span><input v-model="config.latestVersion" class="input" required pattern="\d+\.\d+\.\d+" /></label>
        </div>
        <p class="muted small">Below minimum: the app must update before it can be used. Below recommended: the app suggests updating and can be dismissed.</p>
        <label class="field"><span>Store link</span><input v-model="config.storeUrl" class="input" type="url" placeholder="https://" /></label>
        <label class="field"><span>Update message</span><input v-model="config.updateMessage" class="input" maxlength="300" placeholder="A new version is ready, with fixes and improvements." /></label>
        <label class="field"><span>Release notes</span><textarea v-model="config.releaseNotes" class="input" maxlength="4000"></textarea></label>
        <label class="check"><input v-model="config.maintenanceEnabled" type="checkbox" /><span><b>Maintenance mode</b><br /><span class="muted small">Everyone using this app sees the message below and cannot continue.</span></span></label>
        <label v-if="config.maintenanceEnabled" class="field"><span>Maintenance message</span><input v-model="config.maintenanceMessage" class="input" maxlength="300" required placeholder="We are making improvements. Please try again in a little while." /></label>
      </fieldset>
      <p v-if="errors[keyOf(config)]" class="notice danger" role="alert">{{ errors[keyOf(config)] }}</p>
      <div class="row between">
        <span class="muted small">Last changed {{ dateTime(config.updatedAt) }}</span>
        <button v-if="editable" class="btn primary" :disabled="saving === keyOf(config)"><Icon name="check" :size="16" />{{ saving === keyOf(config) ? 'Saving…' : 'Save' }}</button>
      </div>
    </form>
  </div>
</template>

<style scoped>
.versions { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; }
@media (max-width: 420px) { .versions { grid-template-columns: minmax(0, 1fr); } }
</style>
