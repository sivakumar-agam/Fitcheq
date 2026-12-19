<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AuthLegal from '../components/AuthLegal.vue'
import GymArt from '../components/GymArt.vue'
import Icon from '../components/Icon.vue'
import PasswordField from '../components/PasswordField.vue'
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
  <div class="auth split">
    <aside class="auth-art">
      <GymArt variant="full" />
      <h2>The control room for every Fitcheq gym.</h2>
      <p>Onboard gyms, manage plans and billing, and keep the platform healthy.</p>
      <div class="points"><span><Icon name="building" :size="14" />Gym onboarding</span><span><Icon name="receipt" :size="14" />Plans and invoices</span><span><Icon name="activity" :size="14" />Activity log</span></div>
    </aside>
    <div class="auth-form">
      <form class="card stack" @submit.prevent="submit">
        <div class="auth-brand">
          <span class="brand-mark"><svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M3 12h2M7 8v8M11 4v16M15 7v10M19 10v4" /></svg></span>
          <div>
            <h1>Fitcheq Admin</h1>
            <p class="muted small">Sign in to manage the platform</p>
          </div>
        </div>
        <p v-if="route.query.expired && !error" class="notice warning">Your session ended. Sign in again.</p>
        <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
        <label class="field">
          <span>Email</span>
          <input v-model="email" class="input" type="email" autocomplete="username" required autofocus />
        </label>
        <PasswordField v-model="password" label="Password" autocomplete="current-password" required />
        <button class="btn primary lg" :disabled="busy">{{ busy ? 'Signing in…' : 'Sign in' }}</button>
      </form>
      <AuthLegal />
    </div>
  </div>
</template>
