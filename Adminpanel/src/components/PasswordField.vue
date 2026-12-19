<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue'
import Icon from './Icon.vue'
import { hint as hintCls, input, labelCls } from '../lib/ui'

/**
 * A labelled password input with a show/hide control.
 * The control only switches this input between type=password and type=text in the browser: it reveals what is
 * being typed, nothing else. Hidden by default, hidden again when the form is submitted, never logged or stored.
 * `auth` gives the larger sign-in card styling.
 */
const model = defineModel<string>({ required: true })
defineProps<{ label: string; autocomplete: 'current-password' | 'new-password'; hint?: string; required?: boolean; minlength?: number; auth?: boolean }>()
const shown = ref(false)
const el = ref<HTMLInputElement>()
const hide = () => (shown.value = false)
let form: HTMLFormElement | null = null
onMounted(() => {
  form = el.value?.form ?? null
  form?.addEventListener('submit', hide)
})
onBeforeUnmount(() => form?.removeEventListener('submit', hide))
const authInput = 'block min-h-[52px] w-full rounded-xl border border-[#4d4943] bg-[#100f0f] pr-14 pl-11 text-base text-ink placeholder:text-muted'
</script>

<template>
  <label class="block">
    <span :class="auth ? 'mb-2 block text-sm font-semibold' : `mb-1.5 ${labelCls}`">{{ label }}</span>
    <span class="relative block">
      <span v-if="auth" class="pointer-events-none absolute inset-y-0 left-4 grid place-items-center text-muted"><Icon name="lock" :size="18" /></span>
      <input ref="el" v-model="model" :class="auth ? authInput : `${input} pr-12`" :type="shown ? 'text' : 'password'" :autocomplete="autocomplete" :required="required" :minlength="minlength" autocapitalize="off" autocorrect="off" spellcheck="false" />
      <button type="button" class="absolute inset-y-1 right-1 grid min-w-11 place-items-center rounded-lg text-muted hover:text-gold" :aria-label="shown ? 'Hide password' : 'Show password'" :aria-pressed="shown" :title="shown ? 'Hide password' : 'Show password'" @click="shown = !shown">
        <Icon :name="shown ? 'eye-off' : 'eye'" :size="18" />
      </button>
    </span>
    <small v-if="hint || $slots.default" :class="hintCls"><slot>{{ hint }}</slot></small>
  </label>
</template>
