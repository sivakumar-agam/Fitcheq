<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, provide, ref } from 'vue'
import { RouterView, useRoute, useRouter } from 'vue-router'
import Dialog from './Dialog.vue'
import Icon, { type IconName } from './Icon.vue'
import { api, can, session, signOut } from '../lib/api'
import { label } from '../lib/format'
import { button, primary } from '../lib/ui'

const route = useRoute()
const router = useRouter()
const navOpen = ref(true)
const mobileOpen = ref(false)
const confirmSignOut = ref(false)
const signingOut = ref(false)
const pending = ref(0)

async function refreshPending() {
  try {
    pending.value = (await api<any[]>('/platform/gyms', { query: { status: 'pending_approval' } })).length
  } catch {
    /* the badge is a hint; the pages report their own errors */
  }
}
provide('refreshPending', refreshPending)
router.afterEach(() => (mobileOpen.value = false))

type Item = { to: string; text: string; icon: IconName; show: boolean }
const groups = computed(() => {
  const all: { name: string; items: Item[] }[] = [
    { name: 'Overview', items: [
      { to: '/', text: 'Dashboard', icon: 'chart', show: true },
      { to: '/gyms', text: 'Gyms', icon: 'building', show: true },
      { to: '/gyms/new', text: 'Onboard gym', icon: 'user-plus', show: can.manageGyms() },
    ] },
    { name: 'Billing', items: [
      { to: '/invoices', text: 'Invoices', icon: 'receipt', show: true },
      { to: '/plans', text: 'Plans', icon: 'layers', show: true },
    ] },
    { name: 'Configuration', items: [
      { to: '/settings', text: 'Platform settings', icon: 'sliders', show: true },
      { to: '/apps', text: 'Mobile apps', icon: 'device', show: true },
      { to: '/admins', text: 'Admin users', icon: 'shield', show: can.managePlatform() },
      { to: '/audit', text: 'Activity log', icon: 'activity', show: true },
    ] },
  ]
  return all.map((g) => ({ ...g, items: g.items.filter((i) => i.show) })).filter((g) => g.items.length)
})
const allItems = computed(() => groups.value.flatMap((g) => g.items))
/** The most specific nav item for this path wins, so /gyms/new does not also light up Gyms. */
const activeTo = computed(() => {
  const p = route.path
  if (p === '/') return '/'
  const hits = allItems.value.filter((i) => i.to !== '/' && (p === i.to || p.startsWith(i.to + '/')))
  return hits.sort((a, b) => b.to.length - a.to.length)[0]?.to ?? (p.startsWith('/gyms/') ? '/gyms' : '')
})
const isActive = (to: string) => activeTo.value === to
const current = computed(() => allItems.value.find((i) => i.to === activeTo.value)?.text ?? 'Dashboard')
const initials = computed(() => (session.admin?.name ?? '').split(/\s+/).filter(Boolean).map((w) => w[0]).slice(0, 2).join('').toUpperCase() || 'FC')
function go(to: string) { mobileOpen.value = false; void router.push(to); scrollTo(0, 0) }
function leave() {
  if (signingOut.value) return
  signingOut.value = true
  signOut()
  void router.push('/login')
}
const onKey = (e: KeyboardEvent) => e.key === 'Escape' && (mobileOpen.value = false)
onMounted(() => {
  void refreshPending()
  addEventListener('keydown', onKey)
})
onBeforeUnmount(() => removeEventListener('keydown', onKey))
</script>

<template>
  <div class="min-h-screen bg-canvas text-ink">
    <a class="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-[70] focus:rounded-lg focus:bg-gold focus:px-3 focus:py-2 focus:text-black" href="#content">Skip to content</a>
    <button v-if="mobileOpen" class="fixed inset-0 z-30 bg-black/65 lg:hidden" aria-label="Close navigation" @click="mobileOpen = false" />
    <aside id="navigation" :class="`fixed inset-y-0 left-0 z-40 w-[234px] flex-col border-r border-edge bg-linear-to-b from-[#151516] to-[#0e0e0f] ${mobileOpen ? 'flex' : 'hidden'} ${navOpen ? 'lg:flex' : 'lg:hidden'}`">
      <button class="flex min-h-[65px] items-center gap-3 border-b border-edge px-4 text-left" aria-label="Fitcheq platform dashboard" @click="go('/')">
        <span class="grid size-10 place-items-center rounded-xl bg-linear-to-br from-[#ebc64c] to-[#b98810] text-black"><svg aria-hidden="true" width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path d="M3 10v4m3-7v10m3-8v6m3-10v14m3-10v6m3-8v10m3-7v4" /></svg></span>
        <span><span class="block text-[23px] leading-none font-extrabold tracking-[-.06em]">fitcheq<span class="text-gold">.</span></span><span class="mt-1 block text-xs font-bold tracking-[.12em] text-gold uppercase">Platform admin</span></span>
      </button>
      <nav aria-label="Main navigation" class="min-h-0 flex-1 overflow-y-auto px-3 py-4">
        <div v-for="group in groups" :key="group.name" class="mb-4">
          <div class="mb-1.5 flex items-center gap-2 px-2.5 text-sm font-bold uppercase tracking-[.09em] text-muted">{{ group.name }}<span class="h-px flex-1 bg-linear-to-r from-edge to-transparent" /></div>
          <button v-for="item in group.items" :key="item.to" :aria-current="isActive(item.to) ? 'page' : undefined" :class="`flex min-h-11 w-full items-center gap-3 rounded-[10px] border px-2.5 text-left text-sm font-semibold ${isActive(item.to) ? 'border-[#64501e] bg-linear-to-r from-[#3a2f16] to-[#262116] text-gold shadow-[inset_2px_0_#dfb83b]' : 'border-transparent text-muted hover:bg-panel hover:text-ink'}`" @click="go(item.to)">
            <Icon :name="item.icon" />{{ item.text }}
            <span v-if="item.to === '/gyms' && pending" class="ml-auto grid min-w-5 place-items-center rounded-full bg-gold px-1.5 text-xs font-bold text-black" :title="`${pending} waiting for approval`">{{ pending }}</span>
          </button>
        </div>
      </nav>
      <div class="border-t border-edge p-3">
        <div class="flex min-h-11 w-full items-center gap-3 rounded-lg px-2 py-2">
          <span aria-hidden="true" class="grid size-9 shrink-0 place-items-center rounded-[10px] border border-[#5a4a25] bg-[#302819] text-sm font-bold text-gold">{{ initials }}</span>
          <span class="min-w-0 flex-1"><span class="block truncate text-sm font-bold">{{ session.admin?.name }}</span><span class="block text-sm text-muted">{{ label(session.admin?.role) }}</span></span>
        </div>
        <button class="flex min-h-11 w-full items-center gap-3 rounded-lg px-2 text-sm font-semibold text-muted hover:bg-panel hover:text-ink" @click="confirmSignOut = true"><Icon name="logout" :size="16" />Sign out</button>
      </div>
    </aside>
    <div :class="navOpen ? 'lg:ml-[234px]' : ''">
      <header class="relative flex min-h-[65px] items-center justify-between gap-3 border-b border-edge bg-[#111112] px-4 sm:px-6">
        <div class="flex min-w-0 items-center gap-2.5 text-sm sm:gap-3">
          <button :class="`${button} size-11 px-0 lg:hidden`" aria-label="Toggle navigation" aria-controls="navigation" :aria-expanded="mobileOpen" @click="mobileOpen = !mobileOpen"><Icon name="menu" :size="17" /></button>
          <button :class="`${button} hidden size-11 px-0 lg:inline-flex`" aria-label="Toggle navigation" aria-controls="navigation" :aria-expanded="navOpen" @click="navOpen = !navOpen"><Icon name="menu" :size="17" /></button>
          <nav aria-label="Breadcrumb" class="flex min-w-0 items-center gap-2.5 sm:gap-3">
            <button class="hidden min-h-11 items-center font-bold text-gold sm:inline-flex" @click="go('/')">Home</button><span class="hidden text-muted sm:block"><Icon name="chevron-right" :size="14" /></span><span class="min-w-0 truncate font-semibold">{{ current }}</span>
          </nav>
        </div>
        <span class="flex items-center gap-2 rounded-[10px] border border-edge px-3 py-2 text-sm font-semibold text-muted"><span class="text-gold"><Icon name="shield" :size="16" /></span>Platform</span>
      </header>
      <main id="content" tabindex="-1" class="mx-auto max-w-[1920px] space-y-5 px-4 py-5 pb-8 outline-none sm:px-6">
        <RouterView v-slot="{ Component }"><component :is="Component" :key="route.fullPath" /></RouterView>
      </main>
    </div>
    <Dialog v-if="confirmSignOut" title="Sign out?" @close="confirmSignOut = false">
      <div class="space-y-4"><p class="text-sm text-muted">Sign out of the Fitcheq platform admin?</p><button :class="primary" :disabled="signingOut" @click="leave">{{ signingOut ? 'Signing out…' : 'Sign out' }}</button></div>
    </Dialog>
  </div>
</template>
