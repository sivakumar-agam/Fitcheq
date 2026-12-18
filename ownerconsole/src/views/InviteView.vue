<script setup lang="ts">
import { ref } from 'vue'
import { useRoute } from 'vue-router'
import { api, errorText } from '../lib/api'

const route = useRoute()
const password = ref('')
const confirm = ref('')
const busy = ref(false)
const error = ref('')
const done = ref<{ gymName: string; passwordSet: boolean } | null>(null)

async function submit() {
  error.value = ''
  if (password.value !== confirm.value) {
    error.value = 'The two passwords do not match'
    return
  }
  busy.value = true
  try {
    done.value = await api('/public/invites/accept', { body: { token: route.params.token, password: password.value } })
  } catch (e) {
    error.value = errorText(e)
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="auth">
    <div v-if="done" class="card stack">
      <h1 style="font-size: 19px">You're in</h1>
      <RouterLink to="/login" class="btn primary" style="align-self:flex-start">Go to sign in</RouterLink>
      <p v-if="done.passwordSet">Your account at <b>{{ done.gymName }}</b> is ready. Sign in with your mobile number and the password you just chose.</p>
      <p v-else>You now have access to <b>{{ done.gymName }}</b>. You already had a Fitcheq account, so keep using your existing password.</p>
    </div>
    <form v-else class="card stack" @submit.prevent="submit">
      <div>
        <h1 style="font-size: 19px">Set up your account</h1>
        <p class="muted small">Choose a password to finish joining your gym on Fitcheq.</p>
      </div>
      <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
      <label class="field">
        <span>Password</span>
        <input v-model="password" class="input" type="password" autocomplete="new-password" minlength="10" required />
        <small>At least 10 characters.</small>
      </label>
      <label class="field">
        <span>Confirm password</span>
        <input v-model="confirm" class="input" type="password" autocomplete="new-password" required />
      </label>
      <button class="btn primary" style="height: 40px" :disabled="busy">{{ busy ? 'Saving…' : 'Create account' }}</button>
    </form>
  </div>
</template>
