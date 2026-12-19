<script setup lang="ts">
import { computed, ref } from 'vue'
import EmptyState from '../components/EmptyState.vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, errorText } from '../lib/api'
import { dateTime } from '../lib/format'
import { button, chip, errorNotice, table, tableWrap, td, th, tr } from '../lib/ui'
import { useLoad } from '../lib/useLoad'

const fetchPage = (before?: string) => api('/platform/audit', { query: { limit: 50, before } })
// The first page is the screen's data; older pages are appended as they are asked for.
const { data: first, loading, error } = useLoad(() => fetchPage(), { fresh: true })
const older = ref<any[]>([])
const olderNext = ref<string | null | undefined>(undefined)
const more = ref(false)
const items = computed<any[]>(() => [...(first.value?.items ?? []), ...older.value])
const next = computed<string | null>(() => (olderNext.value === undefined ? (first.value?.nextBefore ?? null) : olderNext.value))

async function loadMore() {
  if (!next.value) return
  more.value = true
  try {
    const page = await fetchPage(next.value)
    older.value.push(...page.items)
    olderNext.value = page.nextBefore
  } catch (e) {
    error.value = errorText(e)
  } finally {
    more.value = false
  }
}
</script>

<template>
  <PageHeader title="Activity log" eyebrow="Configuration" icon="activity" description="Every change made on the platform, who made it and when. Entries cannot be edited or removed." />
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <Skeleton v-if="loading" kind="table" :rows="8" />
  <Panel v-else title="Platform activity">
    <EmptyState v-if="!items.length" icon="activity" title="Nothing has happened yet" text="Onboarding a gym, changing a plan or recording a payment all leave an entry here." />
    <div v-else :class="tableWrap">
      <table :class="table">
        <thead><tr><th :class="th">When</th><th :class="th">Who</th><th :class="th">What</th><th :class="th">Type</th></tr></thead>
        <tbody>
          <tr v-for="e in items" :key="e.id" :class="tr">
            <td :class="`${td} whitespace-nowrap text-muted`">{{ dateTime(e.createdAt) }}</td>
            <td :class="`${td} whitespace-nowrap`">{{ e.actorName }}</td>
            <td :class="td"><RouterLink v-if="e.tenantId" :to="`/gyms/${e.tenantId}`" class="hover:text-gold hover:underline">{{ e.summary }}</RouterLink><span v-else>{{ e.summary }}</span></td>
            <td :class="`${td} whitespace-nowrap`"><span :class="chip">{{ e.action }}</span></td>
          </tr>
        </tbody>
      </table>
    </div>
    <div v-if="next" class="border-t border-edge p-4 text-center"><button :class="button" type="button" :disabled="more" @click="loadMore"><Icon name="clock" :size="16" />{{ more ? 'Loading…' : 'Show older' }}</button></div>
  </Panel>
</template>
