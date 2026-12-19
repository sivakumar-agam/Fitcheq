<script setup lang="ts">
import { ref } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import StatusBadge from '../components/StatusBadge.vue'
import { api, can, errorText } from '../lib/api'
import { toast } from '../lib/toast'
import { dateTime } from '../lib/format'
import { check, errorNotice, input, labelCls, primary, textarea } from '../lib/ui'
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
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="cards" :rows="4" />
  <Panel v-else-if="configs && !configs.length" title="App configurations"><EmptyState icon="device" title="No app configurations" text="App version rules appear here once the apps are registered on the server." /></Panel>
  <div v-else class="grid gap-4 [grid-template-columns:repeat(auto-fit,minmax(min(360px,100%),1fr))]">
    <form v-for="config in configs" :key="keyOf(config)" @submit.prevent="save(config)">
      <Panel :title="`${config.app === 'member' ? 'Member app' : 'Trainer app'} · ${config.platform === 'ios' ? 'iOS' : 'Android'}`" class="h-full">
        <template #action><StatusBadge :status="config.maintenanceEnabled ? 'suspended' : 'live'" /></template>
        <fieldset :disabled="!editable" class="m-0 min-w-0 space-y-4 border-0 p-4 sm:p-5">
          <div class="grid gap-3 sm:grid-cols-3">
            <label><span :class="labelCls">Minimum</span><input v-model="config.minSupportedVersion" :class="`${input} mt-1.5`" required pattern="\d+\.\d+\.\d+" /></label>
            <label><span :class="labelCls">Recommended</span><input v-model="config.recommendedVersion" :class="`${input} mt-1.5`" required pattern="\d+\.\d+\.\d+" /></label>
            <label><span :class="labelCls">Latest</span><input v-model="config.latestVersion" :class="`${input} mt-1.5`" required pattern="\d+\.\d+\.\d+" /></label>
          </div>
          <p class="text-xs leading-5 text-muted">Below minimum: the app must update before it can be used. Below recommended: the app suggests updating and can be dismissed.</p>
          <label class="block"><span :class="labelCls">Store link</span><input v-model="config.storeUrl" :class="`${input} mt-1.5`" type="url" placeholder="https://" /></label>
          <label class="block"><span :class="labelCls">Update message</span><input v-model="config.updateMessage" :class="`${input} mt-1.5`" maxlength="300" placeholder="A new version is ready, with fixes and improvements." /></label>
          <label class="block"><span :class="labelCls">Release notes</span><textarea v-model="config.releaseNotes" :class="`${textarea} mt-1.5`" maxlength="4000"></textarea></label>
          <label :class="check"><input v-model="config.maintenanceEnabled" type="checkbox" class="mt-1" /><span><b>Maintenance mode</b><br /><span class="text-xs text-muted">Everyone using this app sees the message below and cannot continue.</span></span></label>
          <label v-if="config.maintenanceEnabled" class="block"><span :class="labelCls">Maintenance message</span><input v-model="config.maintenanceMessage" :class="`${input} mt-1.5`" maxlength="300" required placeholder="We are making improvements. Please try again in a little while." /></label>
        </fieldset>
        <p v-if="errors[keyOf(config)]" :class="`${errorNotice} mx-4 mb-4 sm:mx-5`" role="alert">{{ errors[keyOf(config)] }}</p>
        <div class="flex flex-wrap items-center justify-between gap-3 border-t border-edge px-4 py-3 sm:px-5">
          <span class="text-xs text-muted">Last changed {{ dateTime(config.updatedAt) }}</span>
          <button v-if="editable" :class="primary" :disabled="saving === keyOf(config)"><Icon name="check" :size="16" />{{ saving === keyOf(config) ? 'Saving…' : 'Save' }}</button>
        </div>
      </Panel>
    </form>
  </div>
</template>
