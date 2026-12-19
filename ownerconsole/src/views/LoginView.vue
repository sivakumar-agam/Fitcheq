<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AuthLegal from '../components/AuthLegal.vue'
import GymArt from '../components/GymArt.vue'
import Icon from '../components/Icon.vue'
import PasswordField from '../components/PasswordField.vue'
import { errorText, session, signIn, signOut, type GymChoice } from '../lib/api'
import { label } from '../lib/format'

const route = useRoute()
const router = useRouter()
const phone = ref('')
const password = ref('')
const choices = ref<GymChoice[]>([])
const busy = ref(false)
const error = ref('')

async function submit(tenantId?: string) {
  busy.value = true
  error.value = ''
  try {
    const pick = await signIn(phone.value.trim(), password.value, tenantId)
    if (pick) {
      choices.value = pick
      return
    }
    // The console is for people who run the gym. Members use their own app.
    if (session.me?.role === 'member') {
      signOut()
      error.value = 'This console is for gym staff. Members use the Fitcheq member app.'
      return
    }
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
      <h2>Run your gym. Coach every member.</h2>
      <p>Plans, follow-ups, fees and your team, in one calm place.</p>
      <div class="points"><span><Icon name="utensils" :size="14" />Daily meal and workout plans</span><span><Icon name="star" :size="14" />Follow-up scores</span><span><Icon name="receipt" :size="14" />Fees and renewals</span></div>
    </aside>
    <div class="auth-form">
      <form class="card stack" @submit.prevent="submit()">
        <div class="auth-brand">
          <span class="brand-mark"><svg viewBox="0 0 24 24" width="20" height="20" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><path d="M3 12h2M7 8v8M11 4v16M15 7v10M19 10v4" /></svg></span>
          <div>
            <h1>Fitcheq</h1>
            <p class="muted small">Sign in to your gym</p>
          </div>
        </div>
        <p v-if="route.query.expired && !error" class="notice warning">Your session ended. Sign in again.</p>
        <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
        <template v-if="!choices.length">
          <label class="field">
            <span>Mobile number</span>
            <input v-model="phone" class="input" type="tel" inputmode="numeric" autocomplete="username" placeholder="10-digit mobile" required autofocus />
          </label>
          <PasswordField v-model="password" label="Password" autocomplete="current-password" required />
          <button class="btn primary lg" :disabled="busy">{{ busy ? 'Signing in…' : 'Sign in' }}</button>
        </template>
        <template v-else>
          <p><b>Which gym?</b> <span class="muted small">You work at more than one.</span></p>
          <button v-for="c in choices" :key="c.tenantId" type="button" class="btn" style="height: 52px; justify-content: flex-start" :disabled="busy" @click="submit(c.tenantId)">
            <Icon name="building" /><span class="grow" style="text-align: left">{{ c.gymName }}</span><span class="muted small">{{ label(c.role) }}</span><Icon name="chevron-right" :size="16" />
          </button>
        </template>
      </form>
      <AuthLegal />
    </div>
  </div>
</template>
