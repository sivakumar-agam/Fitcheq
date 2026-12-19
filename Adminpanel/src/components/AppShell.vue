<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, provide, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon, { type IconName } from './Icon.vue'
import { api, can, session, signOut } from '../lib/api'
import { label } from '../lib/format'

const router = useRouter()
const route = useRoute()
const menuOpen = ref(false)
const pending = ref(0)
const theme = ref(document.documentElement.dataset.theme ?? 'light')

async function refreshPending() {
  try {
    pending.value = (await api<any[]>('/platform/gyms', { query: { status: 'pending_approval' } })).length
  } catch {
    /* the badge is a hint; the pages report their own errors */
  }
}
provide('refreshPending', refreshPending)
router.afterEach(() => (menuOpen.value = false))

const links = computed(() => {
  const all: { to: string; text: string; icon: IconName; show: boolean; group: string }[] = [
    { to: '/', text: 'Dashboard', icon: 'chart', show: true, group: 'Overview' },
    { to: '/gyms', text: 'Gyms', icon: 'building', show: true, group: 'Overview' },
    { to: '/invoices', text: 'Invoices', icon: 'receipt', show: true, group: 'Billing' },
    { to: '/plans', text: 'Plans', icon: 'layers', show: true, group: 'Billing' },
    { to: '/settings', text: 'Platform settings', icon: 'sliders', show: true, group: 'Configuration' },
    { to: '/apps', text: 'Mobile apps', icon: 'device', show: true, group: 'Configuration' },
    { to: '/admins', text: 'Admin users', icon: 'shield', show: can.managePlatform(), group: 'Configuration' },
    { to: '/audit', text: 'Activity log', icon: 'activity', show: true, group: 'Configuration' },
  ]
  return all.filter((l) => l.show)
})
const isActive = (to: string) => (to === '/' ? route.path === '/' : route.path.startsWith(to))
const crumb = computed(() => links.value.find((l) => isActive(l.to))?.text ?? 'Home')
const initials = computed(() => (session.admin?.name ?? '?').split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase())

function toggleTheme() {
  theme.value = theme.value === 'dark' ? 'light' : 'dark'
  document.documentElement.dataset.theme = theme.value
  localStorage.setItem('fitcheq.admin.theme', theme.value)
}
function leave() {
  signOut()
  void router.push('/login')
}
const onKey = (e: KeyboardEvent) => e.key === 'Escape' && (menuOpen.value = false)
onMounted(() => {
  void refreshPending()
  addEventListener('keydown', onKey)
})
onBeforeUnmount(() => removeEventListener('keydown', onKey))
</script>

<template>
  <div class="shell">
    <a class="skip" href="#content">Skip to content</a>
    <button class="scrim" :class="{ open: menuOpen }" type="button" tabindex="-1" aria-label="Close menu" @click="menuOpen = false"></button>
    <aside id="sidebar" class="sidebar" :class="{ open: menuOpen }">
      <div class="brand">
        <span class="brand-mark"><svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M3 12h2M7 8v8M11 4v16M15 7v10M19 10v4M21 12h0" /></svg></span>
        <span class="brand-text">fitcheq.<small>PLATFORM ADMIN</small></span>
      </div>
      <nav class="nav" aria-label="Main">
        <template v-for="(l, i) in links" :key="l.to">
          <div v-if="l.group !== links[i - 1]?.group" class="nav-group"><span>{{ l.group }}</span></div>
          <RouterLink class="nav-link" :to="l.to" active-class="" exact-active-class="" :class="{ 'router-link-active': isActive(l.to) }" :aria-current="isActive(l.to) ? 'page' : undefined">
            <Icon :name="l.icon" />{{ l.text }}
            <span v-if="l.to === '/gyms' && pending" class="nav-count" :title="`${pending} waiting for approval`">{{ pending }}</span>
          </RouterLink>
        </template>
      </nav>
      <div class="foot">
        <div class="who"><span class="avatar">{{ initials }}</span><div><div class="name">{{ session.admin?.name }}</div><div class="small">{{ label(session.admin?.role) }}</div></div></div>
        <div class="foot-actions">
          <button class="btn ghost sm" type="button" @click="toggleTheme"><Icon :name="theme === 'dark' ? 'sun' : 'moon'" :size="15" />{{ theme === 'dark' ? 'Light theme' : 'Dark theme' }}</button>
          <button class="btn ghost sm" type="button" @click="leave"><Icon name="logout" :size="15" />Sign out</button>
        </div>
      </div>
    </aside>
    <main>
      <header class="topbar">
        <button class="icon-btn menu-btn" type="button" aria-label="Open menu" aria-controls="sidebar" :aria-expanded="menuOpen" @click="menuOpen = !menuOpen"><Icon name="menu" /></button>
        <nav class="crumbs" aria-label="Breadcrumb"><RouterLink to="/">Home</RouterLink><Icon name="chevron-right" :size="14" /><b>{{ crumb }}</b></nav>
        <span class="gym-chip"><Icon name="shield" :size="15" />Platform</span>
      </header>
      <div id="content" class="page" tabindex="-1">
        <RouterView v-slot="{ Component }"><Transition name="route" mode="out-in"><div :key="$route.fullPath"><component :is="Component" /></div></Transition></RouterView>
      </div>
    </main>
  </div>
</template>
