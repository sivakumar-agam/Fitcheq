<script setup lang="ts">
import { computed, ref } from 'vue'
import { RouterView, useRoute, useRouter } from 'vue-router'
import { can, session, signOut } from '../lib/api'
import Dialog from './Dialog.vue'
import Icon from './Icon.vue'
import { notice, notify } from './notice'
import type { IconName } from './paths'
import { button, primary } from './tokens'

const route = useRoute()
const router = useRouter()
const role = computed(() => session.me?.role)
const navOpen = ref(true)
const mobileOpen = ref(false)
const signingOut = ref(false)
const confirmSignOut = ref(false)

type Item = { to: string; text: string; icon: IconName; show: boolean }
const groups = computed<{ name: string; items: Item[] }[]>(() => {
  const trainer = role.value === 'trainer'
  const all: { name: string; items: Item[] }[] = [
    { name: 'Overview', items: [
      { to: '/overview', text: 'Business', icon: 'home', show: can.viewReports() },
      { to: '/today', text: 'Today', icon: 'calendar', show: trainer },
      { to: '/members', text: 'Members', icon: 'users', show: true },
    ] },
    { name: 'Performance', items: [
      { to: '/clients', text: trainer ? 'My clients' : 'Client performance', icon: 'line', show: can.coach() },
      { to: '/trainer-performance', text: trainer ? 'My score' : 'Trainer performance', icon: 'bars', show: can.coach() },
      { to: '/trainers', text: 'Trainers', icon: 'star', show: can.viewStaff() && !trainer },
    ] },
    { name: 'Management', items: [
      { to: '/fees', text: 'Fee plans', icon: 'receipt', show: can.viewFees() },
      { to: '/gym', text: 'Gym profile', icon: 'clock', show: can.manageStaff() },
      { to: '/facilities', text: 'Facilities', icon: 'building', show: can.manageStaff() },
      { to: '/diets', text: 'Diets', icon: 'diet', show: can.coach() },
      { to: '/workouts', text: 'Workouts', icon: 'logo', show: can.coach() },
      { to: '/posts', text: 'Events and messages', icon: 'chat', show: can.manageStaff() },
      { to: '/requests', text: 'Deletion requests', icon: 'close', show: can.manageStaff() },
    ] },
  ]
  return all.map((g) => ({ ...g, items: g.items.filter((i) => i.show) })).filter((g) => g.items.length)
})
const allItems = computed(() => groups.value.flatMap((g) => g.items))
const current = computed(() => (route.path.startsWith('/profile') ? 'My profile' : allItems.value.find((i) => route.path === i.to || route.path.startsWith(i.to + '/'))?.text ?? 'Business'))
const isActive = (to: string) => route.path === to || route.path.startsWith(to + '/')
const isBusiness = computed(() => route.path === '/overview')
const initials = computed(() => (session.me?.name ?? '').split(/\s+/).filter(Boolean).map((w) => w[0]).slice(0, 2).join('').toUpperCase() || 'FC')
function go(to: string) { mobileOpen.value = false; void router.push(to); scrollTo(0, 0) }
function leave() {
  if (signingOut.value) return
  signingOut.value = true
  signOut()
  void router.push('/login')
}
</script>

<template>
  <div class="min-h-screen bg-canvas text-ink">
    <button v-if="mobileOpen" class="fixed inset-0 z-30 bg-black/65 lg:hidden" aria-label="Close navigation" @click="mobileOpen = false" />
    <aside id="navigation" :class="`fixed inset-y-0 left-0 z-40 w-[234px] flex-col border-r border-edge bg-linear-to-b from-[#151516] to-[#0e0e0f] ${mobileOpen ? 'flex' : 'hidden'} ${navOpen ? 'lg:flex' : 'lg:hidden'}`">
      <button class="flex min-h-[65px] items-center gap-3 border-b border-edge px-4 text-left" aria-label="Fitcheq Business dashboard" @click="go(role === 'trainer' ? '/today' : '/overview')">
        <span class="grid size-10 place-items-center rounded-xl bg-linear-to-br from-[#ebc64c] to-[#b98810] text-black"><Icon name="logo" :size="23" /></span>
        <span><span class="block text-[23px] leading-none font-extrabold tracking-[-.06em]">fitcheq<span class="text-gold">.</span></span><span class="mt-1 block text-xs font-bold tracking-[.12em] text-gold uppercase">Gym Management</span></span>
      </button>
      <nav aria-label="Main navigation" class="min-h-0 flex-1 overflow-y-auto px-3 py-4">
        <div v-for="group in groups" :key="group.name" class="mb-4">
          <div class="mb-1.5 flex items-center gap-2 px-2.5 text-sm font-bold uppercase tracking-[.09em] text-muted">{{ group.name }}<span class="h-px flex-1 bg-linear-to-r from-edge to-transparent" /></div>
          <button v-for="item in group.items" :key="item.to" :aria-current="isActive(item.to) ? 'page' : undefined" :class="`flex min-h-11 w-full items-center gap-3 rounded-[10px] border px-2.5 text-left text-sm font-semibold ${isActive(item.to) ? 'border-[#64501e] bg-linear-to-r from-[#3a2f16] to-[#262116] text-gold shadow-[inset_2px_0_#dfb83b]' : 'border-transparent text-muted hover:bg-panel hover:text-ink'}`" @click="go(item.to)"><Icon :name="item.icon" />{{ item.text }}</button>
        </div>
      </nav>
      <div class="border-t border-edge p-3">
        <button type="button" :aria-current="route.path.startsWith('/profile') ? 'page' : undefined" class="flex min-h-11 w-full items-center gap-3 rounded-lg px-2 py-2 text-left hover:bg-panel aria-[current=page]:bg-panel" @click="go('/profile')">
          <span aria-hidden="true" class="grid size-9 shrink-0 place-items-center rounded-[10px] border border-[#5a4a25] bg-[#302819] text-sm font-bold text-gold">{{ initials }}</span>
          <span class="min-w-0 flex-1"><span class="block truncate text-sm font-bold">{{ session.me?.name || 'Workspace staff' }}</span><span class="block text-sm text-muted">My profile</span></span>
          <Icon name="right" :size="15" />
        </button>
        <button class="flex min-h-11 w-full items-center gap-3 rounded-lg px-2 text-sm font-semibold text-muted hover:bg-panel hover:text-ink" @click="confirmSignOut = true"><Icon name="logout" :size="16" />Sign out</button>
      </div>
    </aside>
    <div :data-page="isBusiness ? 'business' : undefined" :class="`group/workspace data-[page=business]:min-h-screen data-[page=business]:bg-linear-to-b data-[page=business]:from-[#18181b] data-[page=business]:to-canvas data-[page=business]:to-[32rem] ${navOpen ? 'lg:ml-[234px]' : ''}`">
      <header class="relative flex min-h-[65px] items-center justify-between gap-3 border-b border-edge bg-[#111112] px-4 group-data-[page=business]/workspace:shadow-[0_6px_20px_#0005] sm:px-6">
        <div class="flex min-w-0 items-center gap-2.5 text-sm sm:gap-3">
          <button :class="`${button} size-11 px-0 lg:hidden`" aria-label="Toggle navigation" aria-controls="navigation" :aria-expanded="mobileOpen" @click="mobileOpen = !mobileOpen"><Icon name="menu" :size="17" /></button>
          <button :class="`${button} hidden size-11 px-0 lg:inline-flex`" aria-label="Toggle navigation" aria-controls="navigation" :aria-expanded="navOpen" @click="navOpen = !navOpen"><Icon name="menu" :size="17" /></button>
          <button class="hidden min-h-11 items-center font-bold text-gold sm:inline-flex" @click="go(role === 'trainer' ? '/today' : '/overview')">Home</button><span class="hidden text-muted sm:block"><Icon name="right" :size="14" /></span><span class="min-w-0 truncate font-semibold">{{ current }}</span>
        </div>
        <span class="flex items-center gap-2 rounded-[10px] border border-edge px-3 py-2 text-sm font-semibold text-muted"><span class="text-gold"><Icon name="building" :size="16" /></span>{{ session.gymName }}</span>
      </header>
      <main id="content" class="mx-auto max-w-[1920px] space-y-5 px-4 py-5 group-data-[page=business]/workspace:pb-8 sm:px-6">
        <RouterView v-slot="{ Component }"><component :is="Component" /></RouterView>
      </main>
    </div>
    <div role="status" :class="notice ? 'fixed right-4 bottom-4 z-[60] flex max-w-[calc(100%-2rem)] items-center gap-3 rounded-xl border border-edge bg-panel pl-4 shadow-xl' : 'sr-only'">
      <template v-if="notice"><span class="text-sm">{{ notice }}</span><button class="grid size-11 shrink-0 place-items-center rounded-xl text-muted hover:text-ink" aria-label="Dismiss message" @click="notify('')"><Icon name="close" :size="17" /></button></template>
    </div>
    <Dialog v-if="confirmSignOut" title="Sign out?" @close="confirmSignOut = false">
      <div class="space-y-4"><p class="text-sm text-muted">Sign out of the Fitcheq workspace?</p><button :class="primary" :disabled="signingOut" @click="leave">{{ signingOut ? 'Signing out…' : 'Sign out' }}</button></div>
    </Dialog>
  </div>
</template>
