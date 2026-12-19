<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import Icon from '../components/Icon.vue'
import LoginScreen from '../components/LoginScreen.vue'
import PasswordField from '../components/PasswordField.vue'
import { errorText, signIn } from '../lib/api'

const route = useRoute()
const router = useRouter()
const email = ref('')
const password = ref('')
const busy = ref(false)
const error = ref('')
const input = 'block min-h-[52px] w-full rounded-xl border border-[#4d4943] bg-[#100f0f] pr-4 pl-11 text-base text-ink placeholder:text-muted'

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
  <LoginScreen>
    <div class="mb-6 text-center">
      <p class="mb-2 text-sm font-semibold tracking-[.14em] text-gold uppercase">Super admin</p>
      <h1 id="login-heading" class="text-3xl leading-tight font-extrabold tracking-tight sm:text-4xl">Platform admin</h1>
      <p class="mt-2 text-sm leading-6 text-muted">Sign in to manage Fitcheq.</p>
    </div>
    <form :aria-busy="busy" class="space-y-4" @submit.prevent="submit">
      <div>
        <label for="login-email" class="mb-2 block text-sm font-semibold">Email</label>
        <div class="relative">
          <span class="pointer-events-none absolute inset-y-0 left-4 grid place-items-center text-muted"><Icon name="user" :size="18" /></span>
          <input id="login-email" v-model="email" :class="input" type="email" autocomplete="username" placeholder="you@fitcheq.com" required autofocus />
        </div>
      </div>
      <PasswordField v-model="password" auth label="Password" autocomplete="current-password" required />
      <p v-if="route.query.expired && !error" role="status" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">Your session ended. Sign in again.</p>
      <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
      <button type="submit" :disabled="busy" class="mt-1 flex min-h-[52px] w-full items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-extrabold text-[#171104] shadow-[0_5px_18px_#e9c44726] hover:bg-[#f5d568] disabled:cursor-wait disabled:bg-[#c8aa45]"><template v-if="busy">Signing in…</template><template v-else>Sign in <Icon name="chevron-right" :size="18" /></template></button>
    </form>
  </LoginScreen>
</template>
