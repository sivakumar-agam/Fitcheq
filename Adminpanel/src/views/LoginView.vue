<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { errorText, signIn } from '../lib/api'

const route = useRoute()
const router = useRouter()
const email = ref('')
const password = ref('')
const busy = ref(false)
const error = ref('')

async function submit() {
  busy.value = true
  error.value = ''
  try {
    await signIn(email.value.trim(), password.value)
    const next = typeof route.query.next === 'string' && route.query.next.startsWith('/') ? route.query.next : '/'
    await router.replace(next)
  } catch (e) {
    error.value = errorText(e)
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="auth">
    <form class="card stack" @submit.prevent="submit">
      <div class="row">
        <span class="brand-mark">F</span>
        <div>
          <h1 style="font-size: 19px">Fitcheq Admin</h1>
          <p class="muted small">Sign in to manage the platform</p>
        </div>
      </div>
      <p v-if="route.query.expired && !error" class="notice warning">Your session ended. Sign in again.</p>
      <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
      <label class="field">
        <span>Email</span>
        <input v-model="email" class="input" type="email" autocomplete="username" required autofocus />
      </label>
      <label class="field">
        <span>Password</span>
        <input v-model="password" class="input" type="password" autocomplete="current-password" required />
      </label>
      <button class="btn primary" style="height: 40px" :disabled="busy">{{ busy ? 'Signing in…' : 'Sign in' }}</button>
    </form>
  </div>
</template>
