<script setup lang="ts">
import { loginIcons, type LoginIconName } from './login-icons'
defineProps<{ name: LoginIconName }>()
</script>

<template>
  <svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" class="shrink-0"><path :d="loginIcons[name]" /></svg>
</template>
