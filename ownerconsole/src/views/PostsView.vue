<script setup lang="ts">
import { reactive, ref } from 'vue'
import AppDialog from '../components/AppDialog.vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can } from '../lib/api'
import { toast } from '../lib/toast'
import { useAction, useLoad } from '../lib/useLoad'

const { data, loading, error, reload } = useLoad(() => api<any[]>('/posts'))
const adding = ref(false)
const removing = ref<any>(null)
const form = reactive({ kind: 'message', title: '', body: '', eventOn: '' })
const { busy, error: formError, run } = useAction()
const editable = () => can.manageStaff() && can.writable()
const dateText = (d: string) => new Date(`${d}T00:00:00`).toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short' })

function open() {
  formError.value = ''
  Object.assign(form, { kind: 'message', title: '', body: '', eventOn: '' })
  adding.value = true
}
async function save() {
  const body = { kind: form.kind, title: form.title, body: form.body, eventOn: form.kind === 'event' ? form.eventOn || undefined : undefined }
  if (await run(() => api('/posts', { body }))) {
    adding.value = false
    toast('Posted to your members 🎉')
    await reload()
  }
}
async function remove() {
  if (await run(() => api(`/posts/${removing.value.id}`, { method: 'DELETE' }))) {
    removing.value = null
    toast('Post deleted')
    await reload()
  }
}
</script>

<template>
  <PageHeader title="Events and messages" eyebrow="Management" icon="message" description="Announcements your members see in their app. Past events drop off after a day.">
    <template v-if="editable()" #actions><button class="btn primary" type="button" @click="open()"><Icon name="plus" :size="16" />New post</button></template>
  </PageHeader>
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <Skeleton v-else-if="loading" kind="list" :rows="3" />
  <div v-else class="card flush">
    <EmptyState v-if="data && !data.length" icon="megaphone" title="Nothing posted yet" text="Share a holiday closure, a new batch timing or a weekend event. It shows on every member's home screen.">
      <button v-if="editable()" class="btn primary" type="button" @click="open()"><Icon name="plus" :size="16" />Write the first one</button>
    </EmptyState>
    <div v-for="p in data" :key="p.id" class="list-row">
      <div class="list-main">
        <span class="itile sm" :class="p.kind === 'event' ? 'info' : ''"><Icon :name="p.kind === 'event' ? 'calendar' : 'megaphone'" :size="16" /></span>
        <div><span class="badge plain" :class="p.kind === 'event' ? 'info' : ''">{{ p.kind === 'event' ? 'Event · ' + dateText(p.eventOn) : 'Message' }}</span>
          <div style="margin-top: 4px"><b>{{ p.title }}</b></div><div v-if="p.body" class="muted small" style="white-space: pre-wrap">{{ p.body }}</div></div>
      </div>
      <button v-if="editable()" class="btn ghost sm" type="button" @click="removing = p"><Icon name="trash" :size="14" />Delete</button>
    </div>
  </div>
  <AppDialog v-if="adding" open title="New post" confirm-label="Post" :busy="busy" :error="formError" @close="adding = false" @confirm="save">
    <div class="seg" role="group" aria-label="Kind" style="align-self: flex-start"><button type="button" :aria-pressed="form.kind === 'message'" @click="form.kind = 'message'"><Icon name="megaphone" :size="14" />Message</button><button type="button" :aria-pressed="form.kind === 'event'" @click="form.kind = 'event'"><Icon name="calendar" :size="14" />Event</button></div>
    <label class="field"><span>Title</span><input v-model="form.title" class="input" required maxlength="120" placeholder="Gym closed on Sunday" /></label>
    <label v-if="form.kind === 'event'" class="field"><span>Date</span><input v-model="form.eventOn" class="input" type="date" required /></label>
    <label class="field"><span>Details</span><textarea v-model="form.body" class="input" rows="3" maxlength="2000" placeholder="Timings, what to bring, who to ask"></textarea></label>
  </AppDialog>
  <AppDialog v-if="removing" open title="Delete post?" confirm-label="Delete" danger :busy="busy" :error="formError" @close="removing = null" @confirm="remove">
    <p>“{{ removing.title }}” will disappear from your members' app.</p>
  </AppDialog>
</template>
