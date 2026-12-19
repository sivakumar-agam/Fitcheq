<script setup lang="ts">
import { ref } from 'vue'
import { useRoute } from 'vue-router'
import LoginIcon from '../figma/LoginIcon.vue'
import LoginScreen from '../figma/LoginScreen.vue'
import PasswordInput from '../figma/login-PasswordInput.vue'
import { api, errorText } from '../lib/api'

const route = useRoute()
const password = ref('')
const confirm = ref('')
const busy = ref(false)
const error = ref('')
const done = ref<{ gymName: string; passwordSet: boolean } | null>(null)

async function submit() {
  if (busy.value) return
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
    <template #default>
    <template v-if="done">
      <div class="mb-6 text-center">
        <span class="mx-auto mb-4 grid size-14 place-items-center rounded-2xl border border-[#67542c] bg-[#3a301c] text-gold"><LoginIcon name="check" /></span>
        <h1 id="login-heading" class="text-3xl leading-tight font-extrabold tracking-tight">You're in</h1>
        <p v-if="done.passwordSet" class="mt-2 text-sm leading-6 text-muted">Your account at <strong class="text-ink">{{ done.gymName }}</strong> is ready. Sign in with your email address and the password you just chose.</p>
        <p v-else class="mt-2 text-sm leading-6 text-muted">You now have access to <strong class="text-ink">{{ done.gymName }}</strong>. You already had a Fitcheq account, so keep using your existing password.</p>
      </div>
      <RouterLink to="/login" class="flex min-h-[52px] w-full items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-extrabold text-[#171104] shadow-[0_5px_18px_#e9c44726] hover:bg-[#f5d568]">Go to sign in <LoginIcon name="arrow" /></RouterLink>
    </template>
    <template v-else>
      <div class="mb-6 text-center">
        <p class="mb-2 text-sm font-semibold tracking-[.14em] text-gold uppercase">Staff workspace</p>
        <h1 id="login-heading" class="text-3xl leading-tight font-extrabold tracking-tight sm:text-4xl">Set up your account</h1>
        <p class="mt-2 text-sm leading-6 text-muted">Choose a password to finish joining your gym on Fitcheq.</p>
      </div>
      <form :aria-busy="busy" class="space-y-4" @submit.prevent="submit">
        <PasswordInput id="invite-password" v-model="password" label="Password" autocomplete="new-password" placeholder="At least 10 characters" :minlength="10"><p class="mt-1.5 text-sm text-muted">At least 10 characters.</p></PasswordInput>
        <PasswordInput id="invite-confirm" v-model="confirm" label="Confirm password" autocomplete="new-password" placeholder="Enter it again"><p v-if="confirm" :class="`mt-1.5 text-sm ${confirm === password ? 'text-gold' : 'text-muted'}`">{{ confirm === password ? 'The passwords match.' : 'The passwords do not match yet.' }}</p></PasswordInput>
        <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
        <button type="submit" :disabled="busy" class="mt-1 flex min-h-[52px] w-full items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-extrabold text-[#171104] shadow-[0_5px_18px_#e9c44726] hover:bg-[#f5d568] disabled:cursor-wait disabled:bg-[#c8aa45]"><template v-if="busy">Saving…</template><template v-else>Create account <LoginIcon name="arrow" /></template></button>
      </form>
    </template>
    </template>
    <template v-if="!done" #agree><span class="w-full text-center text-muted">By creating an account you agree to the</span></template>
  </LoginScreen>
</template>
