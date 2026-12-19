<script setup lang="ts">
import { RouterLink } from 'vue-router'
import { legalPages } from '../lib/api'

const year = new Date().getFullYear()
</script>

<template>
  <footer class="site-footer">
    <div class="container">
      <div class="footer-inner">
        <div class="footer-brand">
          <RouterLink class="brand" to="/" aria-label="Fitcheq home">
            <span class="brand-mark" aria-hidden="true">
              <svg viewBox="0 0 24 24" fill="none">
                <path d="M6 19V5h11M6 12h8" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
            </span>
            <span>Fitcheq</span>
          </RouterLink>
          <p>Gym management for Indian gyms. Plans, tracking and fees in one simple app.</p>
          <RouterLink class="btn primary footer-cta" to="/signup">
            Start free trial
            <svg class="icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">
              <path d="M4 10h12m-5-5 5 5-5 5" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </RouterLink>
        </div>

        <nav class="footer-col" aria-label="Product">
          <h2>Product</h2>
          <RouterLink :to="{ path: '/', hash: '#how-it-works' }">How it works</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#features' }">Features</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#roles' }">For every role</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#pricing' }">Pricing</RouterLink>
          <RouterLink :to="{ path: '/', hash: '#faq' }">FAQ</RouterLink>
        </nav>

        <nav class="footer-col" aria-label="Legal">
          <h2>Legal</h2>
          <RouterLink v-for="page in legalPages" :key="page.slug" :to="page.path">{{ page.short }}</RouterLink>
        </nav>
      </div>

      <div class="footer-bottom">
        <p>© {{ year }} Fitcheq · Your gym's data stays yours.</p>
        <p>Built for Indian gyms · Prices in ₹</p>
      </div>
    </div>
  </footer>
</template>
