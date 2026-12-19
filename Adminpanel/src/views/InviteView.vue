<script setup lang="ts">
import { ref } from 'vue'
import { useRoute } from 'vue-router'
import Icon from '../components/Icon.vue'
import LoginScreen from '../components/LoginScreen.vue'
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
  <LoginScreen>
    <div v-if="done" class="space-y-3 text-center">
      <span class="mx-auto grid size-14 place-items-center rounded-full border border-[#2f6b45] bg-[#13281c] text-[#86e0a8]"><Icon name="check" :size="26" /></span>
      <h1 id="login-heading" class="text-2xl font-extrabold tracking-tight">You're in</h1>
      <p v-if="done.passwordSet" class="text-sm leading-6">Your owner account for <b>{{ done.gymName }}</b> is ready. Sign in with your mobile number and the password you just chose.</p>
      <p v-else class="text-sm leading-6">You are now the owner of <b>{{ done.gymName }}</b>. You already had a Fitcheq account, so keep using your existing password.</p>
      <p class="text-sm leading-6 text-muted">Next: open your gym console and sign in to add your trainers, fee plans and members.</p>
    </div>
    <form v-else class="space-y-4" :aria-busy="busy" @submit.prevent="submit">
      <div class="mb-2 text-center">
        <p class="mb-2 text-sm font-semibold tracking-[.14em] text-gold uppercase">Gym owner invite</p>
        <h1 id="login-heading" class="text-2xl leading-tight font-extrabold tracking-tight sm:text-3xl">Set up your owner account</h1>
        <p class="mt-2 text-sm leading-6 text-muted">Choose a password to finish joining Fitcheq.</p>
      </div>
      <PasswordField v-model="password" auth label="Password" autocomplete="new-password" :minlength="10" required hint="At least 10 characters." />
      <PasswordField v-model="confirm" auth label="Confirm password" autocomplete="new-password" required>
        <span v-if="confirm" :class="confirm === password ? 'text-[#86e0a8]' : 'text-[#ff9b9b]'">{{ confirm === password ? 'The passwords match.' : 'The passwords do not match yet.' }}</span>
      </PasswordField>
      <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
      <button type="submit" :disabled="busy" class="mt-1 flex min-h-[52px] w-full items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-extrabold text-[#171104] shadow-[0_5px_18px_#e9c44726] hover:bg-[#f5d568] disabled:cursor-wait disabled:bg-[#c8aa45]">{{ busy ? 'Saving…' : 'Create account' }}</button>
    </form>
    <template v-if="!done" #agree><span class="text-muted">By creating an account you agree to the</span></template>
  </LoginScreen>
</template>
