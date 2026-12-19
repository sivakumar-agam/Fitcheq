<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'

const menuOpen = ref(false)
const scrolled = ref(false)
const progress = ref(0)
const activeHash = ref('')
const route = useRoute()

const links = [
  { label: 'How it works', hash: '#how-it-works' },
  { label: 'Features', hash: '#features' },
  { label: 'Pricing', hash: '#pricing' },
  { label: 'FAQ', hash: '#faq' },
]

let sectionObserver: IntersectionObserver | null = null

function updateScroll(): void {
  const doc = document.documentElement
  const max = doc.scrollHeight - window.innerHeight
  scrolled.value = window.scrollY > 8
  progress.value = max > 0 ? Math.min(1, Math.max(0, window.scrollY / max)) : 0
}

function watchSections(): void {
  sectionObserver?.disconnect()
  sectionObserver = null
  activeHash.value = ''
  if (route.path !== '/' || typeof IntersectionObserver === 'undefined') return

  const sections = links
    .map((link) => document.getElementById(link.hash.slice(1)))
    .filter((el): el is HTMLElement => el !== null)
  if (!sections.length) return

  sectionObserver = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) activeHash.value = `#${entry.target.id}`
      }
    },
    { rootMargin: '-45% 0px -50% 0px' },
  )
  sections.forEach((section) => sectionObserver?.observe(section))
}

onMounted(() => {
  updateScroll()
  watchSections()
  window.addEventListener('scroll', updateScroll, { passive: true })
  window.addEventListener('resize', updateScroll, { passive: true })
})

onBeforeUnmount(() => {
  sectionObserver?.disconnect()
  window.removeEventListener('scroll', updateScroll)
  window.removeEventListener('resize', updateScroll)
})

watch(
  () => route.fullPath,
  () => {
    menuOpen.value = false
    // Wait for the new view to paint before looking up its sections.
    requestAnimationFrame(watchSections)
  },
)
</script>

<template>
  <header class="site-header" :class="{ scrolled }">
    <div class="container header-inner">
      <RouterLink class="brand" to="/" aria-label="Fitcheq home">
        <span class="brand-mark" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none">
            <path d="M6 19V5h11M6 12h8" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </span>
        <span>Fitcheq</span>
      </RouterLink>

      <nav class="site-nav" aria-label="Main">
        <RouterLink
          v-for="link in links"
          :key="link.hash"
          :to="{ path: '/', hash: link.hash }"
          :aria-current="activeHash === link.hash ? 'true' : undefined"
        >
          {{ link.label }}
        </RouterLink>
      </nav>

      <div class="header-actions">
        <RouterLink class="btn primary header-cta" to="/signup">
          Start free trial
          <svg class="icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">
            <path d="M4 10h12m-5-5 5 5-5 5" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </RouterLink>
        <button
          class="menu-button"
          type="button"
          :aria-expanded="menuOpen"
          aria-controls="mobile-nav"
          :aria-label="menuOpen ? 'Close menu' : 'Open menu'"
          @click="menuOpen = !menuOpen"
        >
          <svg v-if="!menuOpen" width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
            <path d="M4 7h16M4 12h16M4 17h16" stroke="currentColor" stroke-width="2" stroke-linecap="round" />
          </svg>
          <svg v-else width="22" height="22" viewBox="0 0 24 24" fill="none" aria-hidden="true">
            <path d="m6 6 12 12M18 6 6 18" stroke="currentColor" stroke-width="2" stroke-linecap="round" />
          </svg>
        </button>
      </div>
    </div>

    <span class="scroll-progress" :style="{ transform: `scaleX(${progress})` }" aria-hidden="true"></span>

    <nav v-show="menuOpen" id="mobile-nav" class="container mobile-nav" aria-label="Mobile">
      <RouterLink v-for="link in links" :key="link.hash" :to="{ path: '/', hash: link.hash }">
        {{ link.label }}
      </RouterLink>
      <RouterLink class="btn primary" to="/signup">Start free trial</RouterLink>
    </nav>
  </header>
</template>
