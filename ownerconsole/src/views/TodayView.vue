<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import Icon from '../figma/Icon.vue'
import Panel from '../figma/Panel.vue'
import type { IconName } from '../figma/paths'
import { bordered, button } from '../figma/tokens'
import RemindDialog from '../components/RemindDialog.vue'
import { api, session } from '../lib/api'
import { statusText } from '../lib/format'
import { useLoad } from '../lib/useLoad'

const router = useRouter()
const { data, loading, error, reload } = useLoad(() => api('/coaching/today'))
const remind = ref<any>(null)
const day = new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'short' })
const first = session.me?.name.split(' ')[0] ?? ''
const rowButton = 'flex min-h-11 w-full items-center justify-between gap-3 px-4 py-2.5 text-left hover:bg-[#202022] sm:px-5'
const attention = (status: string) => status === 'at_risk' || status === 'needs_attention' || status === 'away'
const cards = (d: any): { label: string; value: number; detail: string; icon: IconName; hot: boolean }[] => [
  { label: 'Came today', value: d.came.length, detail: 'marked a workout done', icon: 'check', hot: false },
  { label: 'Away 3+ days', value: d.away.length, detail: 'send them a reminder', icon: 'clock', hot: d.away.length > 0 },
  { label: 'No plan for the next 3 days', value: d.missingPlans.length, detail: 'plan their meals', icon: 'diet', hot: d.missingPlans.length > 0 },
  { label: 'At risk', value: d.counts.at_risk, detail: 'this week', icon: 'alert', hot: d.counts.at_risk > 0 },
]
</script>

<template>
  <header class="relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1a1a1b] to-[#161617] p-5 shadow-business-header sm:p-7">
    <svg aria-hidden="true" viewBox="0 0 400 160" fill="none" stroke="currentColor" class="pointer-events-none absolute -right-8 -bottom-12 -z-10 w-[400px] text-gold/20"><path v-for="y in [0, 21, 42, 63]" :key="y" :transform="`translate(0 ${y})`" d="M0 98h96l45-38h96l52-53h111" /></svg>
    <div><p class="mb-2 flex items-center gap-2 text-sm font-semibold text-gold"><Icon name="calendar" :size="18" /> {{ day }}</p><h1 class="text-4xl font-extrabold tracking-[-.05em] sm:text-[42px]">Today</h1><p class="mt-2 text-sm leading-6 text-muted">Hello {{ first }}. Here is who needs you.</p></div>
  </header>

  <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
  <div v-else-if="loading" class="space-y-5" aria-busy="true" aria-label="Loading today">
    <div class="grid grid-cols-1 gap-4 min-[440px]:grid-cols-2 xl:grid-cols-4"><div v-for="n in 4" :key="n" class="h-[116px] animate-pulse rounded-2xl bg-white/5" /></div>
    <div class="grid gap-4 xl:grid-cols-2"><div v-for="n in 2" :key="n" class="h-64 animate-pulse rounded-2xl bg-white/5" /></div>
  </div>
  <template v-else-if="data">
    <div class="grid grid-cols-1 gap-4 min-[440px]:grid-cols-2 xl:grid-cols-4">
      <article v-for="card in cards(data)" :key="card.label" :class="`${bordered} min-h-[116px] bg-linear-to-br from-[#26262a] to-[#1d1d20] p-4 shadow-business-card`">
        <div class="flex items-start justify-between gap-2"><div><h2 class="text-sm font-semibold text-muted">{{ card.label }}</h2><p :class="`mt-1 text-[29px] leading-none font-extrabold tracking-[-.04em] tabular-nums ${card.hot ? 'text-gold' : 'text-ink'}`">{{ card.value }}</p></div><span class="grid size-9 shrink-0 place-items-center rounded-[10px] border border-[#695421] bg-[#3b3018] text-gold"><Icon :name="card.icon" :size="18" /></span></div>
        <p class="mt-2 text-sm text-muted">{{ card.detail }}</p>
      </article>
    </div>
    <div class="grid items-start gap-4 xl:grid-cols-2">
      <Panel title="Away, chase them">
        <template #action><span v-if="data.away.length" class="rounded-full border border-edge bg-canvas px-2.5 py-1 text-xs font-semibold">{{ data.away.length }}</span></template>
        <p v-if="!data.away.length" class="p-5 text-sm text-muted">Nobody has been away for 3 days. Everyone has shown up recently. Nice work.</p>
        <ul v-else class="divide-y divide-edge">
          <li v-for="c in data.away" :key="c.id" class="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 px-4 py-2.5 sm:px-5">
            <button type="button" class="min-h-11 min-w-0 flex-1 text-left" @click="router.push(`/members/${c.id}`)"><p class="text-sm font-bold">{{ c.name }}</p><p class="text-sm text-muted">{{ c.daysAway }} days away</p></button>
            <div class="flex flex-wrap items-center gap-2.5">
              <span :class="`rounded-full px-2.5 py-1 text-xs font-semibold ${attention(c.status) ? 'bg-[#452826] text-[#ff978e]' : 'bg-[#242426] text-ink'}`">{{ statusText(c.status) }}</span>
              <button type="button" :class="button" :aria-label="`Remind ${c.name} about workouts`" @click="remind = c"><Icon name="chat" :size="15" />Remind</button>
            </div>
          </li>
        </ul>
      </Panel>
      <Panel title="Plan needed">
        <template #action><span v-if="data.missingPlans.length" class="rounded-full border border-edge bg-canvas px-2.5 py-1 text-xs font-semibold">{{ data.missingPlans.length }}</span></template>
        <p v-if="!data.missingPlans.length" class="p-5 text-sm text-muted">Every client has meals planned. The next three days are covered.</p>
        <ul v-else class="divide-y divide-edge">
          <li v-for="c in data.missingPlans" :key="c.id"><button type="button" :class="rowButton" @click="router.push(`/members/${c.id}?tab=plan`)"><span class="text-sm font-bold">{{ c.name }}</span><span :class="`${button} text-gold`">Plan now<Icon name="right" :size="14" /></span></button></li>
        </ul>
      </Panel>
    </div>
    <Panel title="Came today">
      <template #action><span v-if="data.came.length" class="rounded-full border border-edge bg-canvas px-2.5 py-1 text-xs font-semibold">{{ data.came.length }}</span></template>
      <p v-if="!data.came.length" class="p-5 text-sm text-muted">Nobody has marked a workout done yet today. Clients appear here as they finish their workout.</p>
      <ul v-else class="divide-y divide-edge">
        <li v-for="c in data.came" :key="c.id"><button type="button" :class="rowButton" @click="router.push(`/members/${c.id}`)"><span class="text-sm font-bold">{{ c.name }}</span><span class="text-muted"><Icon name="right" :size="16" /></span></button></li>
      </ul>
    </Panel>
  </template>
  <RemindDialog :client="remind" topic="workouts" @close="remind = null" @sent="reload" />
</template>
