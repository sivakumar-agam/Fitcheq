<script setup lang="ts">
import { SITE_URL } from '../lib/site'

/** Small legal links under the sign-in and invite cards. The documents live on the public site. */
defineProps<{ agree?: boolean }>()
</script>

<template>
  <p class="legal-links">
    <template v-if="agree">By creating an account you agree to the </template>
    <a :href="`${SITE_URL}/terms`" target="_blank" rel="noopener">Terms</a><span aria-hidden="true"> · </span>
    <a :href="`${SITE_URL}/privacy`" target="_blank" rel="noopener">Privacy</a><span aria-hidden="true"> · </span>
    <a :href="`${SITE_URL}/data-policy`" target="_blank" rel="noopener">Data policy</a>
  </p>
</template>
