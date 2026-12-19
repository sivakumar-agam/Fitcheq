<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import LoginIcon from '../figma/LoginIcon.vue'
import LoginScreen from '../figma/LoginScreen.vue'
import { errorText, session, signIn, signOut, type GymChoice } from '../lib/api'
import { label } from '../lib/format'

const route = useRoute()
const router = useRouter()
const phone = ref('')
const password = ref('')
const showPassword = ref(false)
const choices = ref<GymChoice[]>([])
const busy = ref(false)
const error = ref('')
const recovery = ref<HTMLDialogElement>()
const input = 'block min-h-[52px] w-full rounded-xl border border-[#4d4943] bg-[#100f0f] px-11 text-base text-ink placeholder:text-muted'

async function submit(tenantId?: string) {
  if (busy.value) return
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
  <LoginScreen>
    <div class="mb-6 text-center">
      <p class="mb-2 text-sm font-semibold tracking-[.14em] text-gold uppercase">Staff workspace</p>
      <h1 id="login-heading" class="text-3xl leading-tight font-extrabold tracking-tight sm:text-4xl">Welcome back</h1>
      <p class="mt-2 text-sm leading-6 text-muted">Sign in to manage your gym.</p>
    </div>
    <form v-if="!choices.length" :aria-busy="busy" class="space-y-4" @submit.prevent="submit()">
      <div>
        <label for="login-mobile" class="mb-2 block text-sm font-semibold">Mobile number</label>
        <div class="relative">
          <span class="pointer-events-none absolute inset-y-0 left-4 grid place-items-center text-muted"><LoginIcon name="phone" /></span>
          <input id="login-mobile" v-model="phone" :class="input" name="mobile" type="tel" inputmode="tel" autocomplete="username" placeholder="+91 98765 43210" required maxlength="40" autofocus />
        </div>
      </div>
      <div>
        <label for="login-password" class="mb-2 block text-sm font-semibold">Password</label>
        <div class="relative">
          <span class="pointer-events-none absolute inset-y-0 left-4 grid place-items-center text-muted"><LoginIcon name="lock" /></span>
          <input id="login-password" v-model="password" :class="`${input} pr-14`" name="password" :type="showPassword ? 'text' : 'password'" autocomplete="current-password" placeholder="Enter your password" required maxlength="512" />
          <button class="absolute inset-y-1 right-1 grid min-w-11 place-items-center rounded-lg text-muted hover:text-gold" type="button" :aria-label="showPassword ? 'Hide password' : 'Show password'" @click="showPassword = !showPassword"><LoginIcon :name="showPassword ? 'hide' : 'eye'" /></button>
        </div>
      </div>
      <p v-if="route.query.expired && !error" role="status" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">Your session ended. Sign in again.</p>
      <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
      <button type="submit" :disabled="busy" class="mt-1 flex min-h-[52px] w-full items-center justify-center gap-2 rounded-xl bg-gold px-4 text-sm font-extrabold text-[#171104] shadow-[0_5px_18px_#e9c44726] hover:bg-[#f5d568] disabled:cursor-wait disabled:bg-[#c8aa45]"><template v-if="busy">Signing in…</template><template v-else>Log in <LoginIcon name="arrow" /></template></button>
    </form>
    <div v-else class="space-y-3">
      <p class="text-sm"><strong class="font-semibold">Which gym?</strong> <span class="text-muted">You work at more than one.</span></p>
      <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">{{ error }}</p>
      <button v-for="c in choices" :key="c.tenantId" type="button" :disabled="busy" class="flex min-h-[52px] w-full items-center gap-3 rounded-xl border border-[#4d4943] bg-[#100f0f] px-4 text-left text-sm font-semibold text-ink hover:border-gold disabled:cursor-wait" @click="submit(c.tenantId)">
        <span class="text-gold"><LoginIcon name="building" /></span><span class="min-w-0 flex-1 truncate">{{ c.gymName }}</span><span class="text-sm font-normal text-muted">{{ label(c.role) }}</span><span class="text-muted"><LoginIcon name="right" /></span>
      </button>
    </div>
    <div class="mt-5 border-t border-edge pt-2 text-center">
      <button type="button" aria-haspopup="dialog" class="min-h-11 rounded-md px-2 text-sm font-semibold text-gold hover:underline" @click="recovery?.showModal()">Forgot Password?</button>
    </div>
    <dialog ref="recovery" aria-labelledby="recovery-title" aria-describedby="recovery-description" class="m-auto max-h-[calc(100dvh-2rem)] w-[calc(100%-2rem)] max-w-sm overflow-y-auto rounded-2xl border border-edge bg-panel p-6 text-ink shadow-2xl backdrop:bg-black/70">
      <h2 id="recovery-title" class="text-xl font-bold tracking-tight">Password help</h2>
      <p id="recovery-description" class="mt-3 text-sm leading-6 text-muted">Contact your gym administrator for help resetting your staff password. This page does not send reset messages.</p>
      <form method="dialog" class="mt-5">
        <button autofocus class="min-h-11 rounded-xl bg-gold px-4 text-sm font-bold text-[#171104] hover:bg-[#f5d568]">Back to login</button>
      </form>
    </dialog>
  </LoginScreen>
</template>
