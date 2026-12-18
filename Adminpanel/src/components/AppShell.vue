<script setup lang="ts">
import { onMounted, provide, ref } from 'vue'
import { useRouter } from 'vue-router'
import { api, can, session, signOut } from '../lib/api'
import { label } from '../lib/format'

const router = useRouter()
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
onMounted(refreshPending)
router.afterEach(() => (menuOpen.value = false))

function toggleTheme() {
  theme.value = theme.value === 'dark' ? 'light' : 'dark'
  document.documentElement.dataset.theme = theme.value
  localStorage.setItem('fitcheq.admin.theme', theme.value)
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
        <span>Fitcheq<small>Platform admin</small></span>
      </div>
      <RouterLink class="nav-link" to="/" :class="{ 'router-link-active': $route.path === '/' }" active-class="">Dashboard</RouterLink>
      <RouterLink class="nav-link" to="/gyms">
        Gyms <span v-if="pending" class="nav-count" :title="`${pending} waiting for approval`">{{ pending }}</span>
      </RouterLink>
      <div class="nav-group">Billing</div>
      <RouterLink class="nav-link" to="/invoices">Invoices</RouterLink>
      <RouterLink class="nav-link" to="/plans">Plans</RouterLink>
      <div class="nav-group">Configuration</div>
      <RouterLink class="nav-link" to="/settings">Platform settings</RouterLink>
      <RouterLink class="nav-link" to="/apps">Mobile apps</RouterLink>
      <RouterLink v-if="can.managePlatform()" class="nav-link" to="/admins">Admin users</RouterLink>
      <RouterLink class="nav-link" to="/audit">Activity log</RouterLink>
      <div class="foot stack-sm">
        <div>
          <div class="name">{{ session.admin?.name }}</div>
          <div class="small">{{ label(session.admin?.role) }}</div>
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
        <RouterView :key="$route.fullPath" />
      </div>
    </main>
  </div>
</template>
