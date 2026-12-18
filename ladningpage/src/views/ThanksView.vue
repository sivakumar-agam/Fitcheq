<script setup lang="ts">
import { RouterLink } from 'vue-router'
</script>

<template>
  <section class="thanks-page" aria-labelledby="thanks-heading">
    <div class="container">
      <div class="thanks-card">
        <span class="thanks-mark" aria-hidden="true">
          <svg viewBox="0 0 24 24" fill="none">
            <path d="m5 12.5 4.5 4.5L19 7" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </span>
        <h1 id="thanks-heading">Thanks — we have your details.</h1>
        <p>
          Our team will review your gym details and send you an invite link to the phone number you gave us. Once you
          have it, you can set up your gym and add your trainers and members.
        </p>
        <div class="thanks-actions">
          <RouterLink class="btn primary" to="/">Back to home</RouterLink>
          <RouterLink class="btn" :to="{ path: '/', hash: '#faq' }">Read the FAQ</RouterLink>
        </div>
      </div>
    </div>
  </section>
</template>
