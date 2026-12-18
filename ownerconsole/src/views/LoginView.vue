<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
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
  <div class="auth">
    <form class="card stack" @submit.prevent="submit()">
      <div class="row">
        <span class="brand-mark">F</span>
        <div>
          <h1 style="font-size: 19px">Fitcheq</h1>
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
        <label class="field">
          <span>Password</span>
          <input v-model="password" class="input" type="password" autocomplete="current-password" required />
        </label>
        <button class="btn primary" style="height: 40px" :disabled="busy">{{ busy ? 'Signing in…' : 'Sign in' }}</button>
      </template>
      <template v-else>
        <p><b>Which gym?</b></p>
        <button v-for="c in choices" :key="c.tenantId" type="button" class="btn" style="height: 48px; justify-content: space-between" :disabled="busy" @click="submit(c.tenantId)">
          <span>{{ c.gymName }}</span><span class="muted small">{{ label(c.role) }}</span>
        </button>
      </template>
    </form>
  </div>
</template>
