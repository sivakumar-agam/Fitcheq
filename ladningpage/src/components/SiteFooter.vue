<script setup lang="ts">
import { RouterLink } from 'vue-router'

const year = new Date().getFullYear()
</script>

<template>
  <footer class="site-footer">
    <div class="container">
      <div class="footer-inner">
        <div class="footer-brand">
          <RouterLink class="brand" to="/" aria-label="Fitcheq home">
            <span class="brand-mark" aria-hidden="true">F</span>
            <span>Fitcheq</span>
          </RouterLink>
          <p>Gym management for Indian gyms. Plans, tracking and fees in one simple app.</p>
        </div>

        <nav class="footer-nav" aria-label="Footer">
          <RouterLink :to="{ path: '/', hash: '#how-it-works' }">How it works</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#features' }">Features</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#pricing' }">Pricing</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#faq' }">FAQ</RouterLink>
          <RouterLink to="/signup">Start free trial</RouterLink>
        </nav>
      </div>

      <p class="footer-bottom">© {{ year }} Fitcheq</p>
    </div>
  </footer>
</template>
