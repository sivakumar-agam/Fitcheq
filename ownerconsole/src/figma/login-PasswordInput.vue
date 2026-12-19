<script setup lang="ts">
import { ref } from 'vue'
import LoginIcon from './LoginIcon.vue'

/** Password field in the sign-in card style: lock icon, show/hide eye. */
defineProps<{ id: string; label: string; autocomplete: string; placeholder?: string; minlength?: number }>()
const model = defineModel<string>({ required: true })
const show = ref(false)
const input = 'block min-h-[52px] w-full rounded-xl border border-[#4d4943] bg-[#100f0f] px-11 pr-14 text-base text-ink placeholder:text-muted'
</script>

<template>
  <div>
    <label :for="id" class="mb-2 block text-sm font-semibold">{{ label }}</label>
    <div class="relative">
      <span class="pointer-events-none absolute inset-y-0 left-4 grid place-items-center text-muted"><LoginIcon name="lock" /></span>
      <input :id="id" v-model="model" :class="input" :type="show ? 'text' : 'password'" :autocomplete="autocomplete" :placeholder="placeholder" :minlength="minlength" required maxlength="512" />
      <button class="absolute inset-y-1 right-1 grid min-w-11 place-items-center rounded-lg text-muted hover:text-gold" type="button" :aria-label="show ? 'Hide password' : 'Show password'" @click="show = !show"><LoginIcon :name="show ? 'hide' : 'eye'" /></button>
    </div>
    <slot />
  </div>
</template>
