<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'
import { can, session, signOut } from '../lib/api'
import { label } from '../lib/format'

const router = useRouter()
const menuOpen = ref(false)
const theme = ref(document.documentElement.dataset.theme ?? 'light')
router.afterEach(() => (menuOpen.value = false))

const role = computed(() => session.me?.role)
const links = computed(() => {
  const all: { to: string; text: string; show: boolean; group?: string }[] = [
    { to: '/overview', text: 'Overview', show: can.viewReports() },
    { to: '/today', text: 'Today', show: role.value === 'trainer' },
    { to: '/members', text: 'Members', show: true },
    { to: '/clients', text: role.value === 'trainer' ? 'My clients' : 'Client performance', show: can.coach() },
    { to: '/trainers', text: role.value === 'trainer' ? 'My score' : 'Trainer performance', show: can.coach() },
    { to: '/library', text: 'Workouts and diets', show: can.coach() },
    { to: '/staff', text: 'Staff and trainers', show: can.viewStaff() && role.value !== 'trainer', group: 'Manage' },
    { to: '/fees', text: 'Fee plans', show: can.viewFees(), group: 'Manage' },
  ]
  return all.filter((l) => l.show)
})

function toggleTheme() {
  theme.value = theme.value === 'dark' ? 'light' : 'dark'
  document.documentElement.dataset.theme = theme.value
  localStorage.setItem('fitcheq.console.theme', theme.value)
}
function leave() {
  signOut()
  void router.push('/login')
}
</script>

<template>
  <div class="shell">
    <aside class="sidebar" :class="{ open: menuOpen }">
      <div class="brand">
        <span class="brand-mark">F</span>
        <span>{{ session.gymName || 'Your gym' }}<small>Fitcheq console</small></span>
      </div>
      <template v-for="(l, i) in links" :key="l.to">
        <div v-if="l.group && l.group !== links[i - 1]?.group" class="nav-group">{{ l.group }}</div>
        <RouterLink class="nav-link" :to="l.to">{{ l.text }}</RouterLink>
      </template>
      <div class="foot stack-sm">
        <div>
          <div class="name">{{ session.me?.name }}</div>
          <div class="small">{{ label(session.me?.role) }}</div>
        </div>
        <div class="row" style="gap: 4px">
          <button class="btn ghost sm" @click="toggleTheme">{{ theme === 'dark' ? 'Light theme' : 'Dark theme' }}</button>
          <button class="btn ghost sm" @click="leave">Sign out</button>
        </div>
      </div>
    </aside>
    <main>
      <div class="page">
        <button class="btn sm menu-btn" style="margin-bottom: 12px" @click="menuOpen = !menuOpen">Menu</button>
        <p v-if="session.me?.access === 'read_only'" class="notice warning" style="margin-bottom: 16px" role="status">
          Your subscription payment is overdue, so this gym is read-only. You can look at everything, but changes are paused until it is paid.
        </p>
        <RouterView :key="$route.fullPath" />
      </div>
    </main>
  </div>
</template>
