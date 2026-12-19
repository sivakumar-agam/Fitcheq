<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon, { type IconName } from './Icon.vue'
import { can, session, signOut } from '../lib/api'
import { label } from '../lib/format'

const router = useRouter()
const route = useRoute()
const menuOpen = ref(false)
const theme = ref(document.documentElement.dataset.theme ?? 'light')
router.afterEach(() => (menuOpen.value = false))

const role = computed(() => session.me?.role)
const links = computed(() => {
  const all: { to: string; text: string; icon: IconName; show: boolean; group: string }[] = [
    { to: '/overview', text: 'Business', icon: 'home', show: can.viewReports(), group: 'Overview' },
    { to: '/today', text: 'Today', icon: 'calendar', show: role.value === 'trainer', group: 'Overview' },
    { to: '/members', text: 'Members', icon: 'users', show: true, group: 'Overview' },
    { to: '/clients', text: role.value === 'trainer' ? 'My clients' : 'Client performance', icon: 'chart', show: can.coach(), group: 'Performance' },
    { to: '/trainers', text: role.value === 'trainer' ? 'My score' : 'Trainer performance', icon: 'star', show: can.coach(), group: 'Performance' },
    { to: '/staff', text: 'Trainers and staff', icon: 'user', show: can.viewStaff() && role.value !== 'trainer', group: 'Management' },
    { to: '/fees', text: 'Fee plans', icon: 'receipt', show: can.viewFees(), group: 'Management' },
    { to: '/gym', text: 'Gym profile', icon: 'clock', show: can.manageStaff(), group: 'Management' },
    { to: '/facilities', text: 'Facilities', icon: 'facility', show: can.manageStaff(), group: 'Management' },
    { to: '/posts', text: 'Events and messages', icon: 'message', show: can.manageStaff(), group: 'Management' },
    { to: '/requests', text: 'Deletion requests', icon: 'user-x', show: can.manageStaff(), group: 'Management' },
    { to: '/library', text: 'Workouts and diets', icon: 'book', show: can.coach(), group: 'Management' },
  ]
  return all.filter((l) => l.show)
})
const crumb = computed(() => links.value.find((l) => route.path.startsWith(l.to))?.text ?? 'Home')
const initials = computed(() => (session.me?.name ?? '?').split(/\s+/).map((w) => w[0]).slice(0, 2).join('').toUpperCase())

function toggleTheme() {
  theme.value = theme.value === 'dark' ? 'light' : 'dark'
  document.documentElement.dataset.theme = theme.value
  localStorage.setItem('fitcheq.console.theme', theme.value)
}
function leave() {
  signOut()
  void router.push('/login')
}
const onKey = (e: KeyboardEvent) => e.key === 'Escape' && (menuOpen.value = false)
onMounted(() => addEventListener('keydown', onKey))
onBeforeUnmount(() => removeEventListener('keydown', onKey))
</script>

<template>
  <div class="shell">
    <a class="skip" href="#content">Skip to content</a>
    <button class="scrim" :class="{ open: menuOpen }" type="button" tabindex="-1" aria-label="Close menu" @click="menuOpen = false"></button>
    <aside id="sidebar" class="sidebar" :class="{ open: menuOpen }">
      <div class="brand">
        <span class="brand-mark"><svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M3 12h2M7 8v8M11 4v16M15 7v10M19 10v4M21 12h0" /></svg></span>
        <span class="brand-text">fitcheq.<small>GYM MANAGEMENT</small></span>
      </div>
      <nav class="nav" aria-label="Main">
        <template v-for="(l, i) in links" :key="l.to">
          <div v-if="l.group !== links[i - 1]?.group" class="nav-group"><span>{{ l.group }}</span></div>
          <RouterLink class="nav-link" :to="l.to"><Icon :name="l.icon" />{{ l.text }}</RouterLink>
        </template>
      </nav>
      <div class="foot">
        <div class="who"><span class="avatar">{{ initials }}</span><div><div class="name">{{ session.me?.name }}</div><div class="small">{{ label(session.me?.role) }}</div></div></div>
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
        <span class="gym-chip"><Icon name="building" :size="15" />{{ session.gymName || 'Your gym' }}</span>
      </header>
      <div id="content" class="page" tabindex="-1">
        <p v-if="session.me?.access === 'read_only'" class="notice warning with-icon" style="margin-bottom: 16px" role="status">
          <Icon name="lock" :size="16" /><span>Your subscription payment is overdue, so this gym is read-only. You can look at everything, but changes are paused until it is paid.</span>
        </p>
        <RouterView v-slot="{ Component }"><Transition name="route" mode="out-in"><div :key="$route.fullPath"><component :is="Component" /></div></Transition></RouterView>
      </div>
    </main>
  </div>
</template>
