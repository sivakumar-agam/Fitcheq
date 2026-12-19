<script setup lang="ts">
import { ref } from 'vue'
import { useRoute } from 'vue-router'
import AuthLegal from '../components/AuthLegal.vue'
import Icon from '../components/Icon.vue'
import PasswordField from '../components/PasswordField.vue'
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
    password.value = confirm.value = ''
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
      <span class="done-mark"><Icon name="check" :size="26" /></span>
      <h1 style="font-size: 19px">You're in</h1>
      <p v-if="done.passwordSet">Your owner account for <b>{{ done.gymName }}</b> is ready. Sign in with your mobile number and the password you just chose.</p>
      <p v-else>You are now the owner of <b>{{ done.gymName }}</b>. You already had a Fitcheq account, so keep using your existing password.</p>
      <p class="muted small">Next: open your gym console and sign in to add your trainers, fee plans and members.</p>
    </div>
    <form v-else class="card stack" @submit.prevent="submit">
      <div class="auth-brand">
        <span class="brand-mark"><Icon name="key" :size="20" /></span>
        <div>
          <h1>Set up your owner account</h1>
          <p class="muted small">Choose a password to finish joining Fitcheq.</p>
        </div>
      </div>
      <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
      <PasswordField v-model="password" label="Password" autocomplete="new-password" :minlength="10" required hint="At least 10 characters." />
      <PasswordField v-model="confirm" label="Confirm password" autocomplete="new-password" required>
        <span v-if="confirm" :class="confirm === password ? 'hint-ok' : 'hint-bad'">{{ confirm === password ? 'The passwords match.' : 'The passwords do not match yet.' }}</span>
      </PasswordField>
      <button class="btn primary lg" :disabled="busy">{{ busy ? 'Saving…' : 'Create account' }}</button>
    </form>
    <AuthLegal :agree="!done" />
  </div>
</template>
