<script setup lang="ts">
import { ref, watch } from 'vue'
import { RouterLink, useRoute } from 'vue-router'

const menuOpen = ref(false)
const route = useRoute()

const links = [
  { label: 'How it works', hash: '#how-it-works' },
  { label: 'Features', hash: '#features' },
  { label: 'Pricing', hash: '#pricing' },
  { label: 'FAQ', hash: '#faq' },
]

watch(
  () => route.fullPath,
  () => {
    menuOpen.value = false
  },
)
</script>

<template>
  <header class="site-header">
    <div class="container header-inner">
      <RouterLink class="brand" to="/" aria-label="Fitcheq home">
        <span class="brand-mark" aria-hidden="true">F</span>
        <span>Fitcheq</span>
      </RouterLink>

      <nav class="site-nav" aria-label="Main">
        <RouterLink v-for="link in links" :key="link.hash" :to="{ path: '/', hash: link.hash }">
          {{ link.label }}
        </RouterLink>
      </nav>

      <div class="header-actions">
        <RouterLink class="btn primary header-cta" to="/signup">Start free trial</RouterLink>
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

    <nav v-show="menuOpen" id="mobile-nav" class="container mobile-nav" aria-label="Mobile">
      <RouterLink v-for="link in links" :key="link.hash" :to="{ path: '/', hash: link.hash }">
        {{ link.label }}
      </RouterLink>
      <RouterLink class="btn primary" to="/signup">Start free trial</RouterLink>
    </nav>
  </header>
</template>
