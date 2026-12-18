<script setup lang="ts">
import { ref } from 'vue'
import { api, errorText } from '../lib/api'
import { dateTime } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const items = ref<any[]>([])
const next = ref<string | null>(null)
const more = ref(false)
const { loading, error } = useLoad(load)

async function load() {
  const page = await api('/platform/audit', { query: { limit: 50, before: next.value ?? undefined } })
  items.value.push(...page.items)
  next.value = page.nextBefore
}
async function loadMore() {
  more.value = true
  try {
    await load()
  } catch (e) {
    error.value = errorText(e)
  } finally {
    more.value = false
  }
}
</script>

<template>
  <div class="page-head">
    <div>
      <h1>Activity log</h1>
      <p class="muted">Every change made on the platform, who made it and when. Entries cannot be edited or removed.</p>
    </div>
  </div>
  <p v-if="error" class="notice danger">{{ error }}</p>
  <div class="card flush">
    <p v-if="loading" class="empty">Loading…</p>
    <p v-else-if="!items.length" class="empty">Nothing has happened yet.</p>
    <div v-else class="table-wrap">
      <table>
        <thead><tr><th>When</th><th>Who</th><th>What</th><th>Type</th></tr></thead>
        <tbody>
          <tr v-for="e in items" :key="e.id">
            <td class="muted nowrap">{{ dateTime(e.createdAt) }}</td>
            <td class="nowrap">{{ e.actorName }}</td>
            <td><RouterLink v-if="e.tenantId" :to="`/gyms/${e.tenantId}`" style="color: inherit">{{ e.summary }}</RouterLink><span v-else>{{ e.summary }}</span></td>
            <td class="muted small nowrap">{{ e.action }}</td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
  <div v-if="next" style="margin-top: 16px"><button class="btn" :disabled="more" @click="loadMore">{{ more ? 'Loading…' : 'Show older' }}</button></div>
</template>
