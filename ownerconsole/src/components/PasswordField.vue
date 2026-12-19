<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue'
import Icon from './Icon.vue'

/**
 * A labelled password input with a show/hide control.
 * The control only switches this input between type=password and type=text in the browser: it reveals what is
 * being typed, nothing else. Hidden by default, hidden again when the form is submitted, never logged or stored.
 */
const model = defineModel<string>({ required: true })
defineProps<{ label: string; autocomplete: 'current-password' | 'new-password'; hint?: string; required?: boolean; minlength?: number }>()
const shown = ref(false)
const input = ref<HTMLInputElement>()
const hide = () => (shown.value = false)
let form: HTMLFormElement | null = null
onMounted(() => {
  form = input.value?.form ?? null
  form?.addEventListener('submit', hide)
})
onBeforeUnmount(() => form?.removeEventListener('submit', hide))
</script>

<template>
  <label class="field">
    <span>{{ label }}</span>
    <span class="pw">
      <input ref="input" v-model="model" class="input" :type="shown ? 'text' : 'password'" :autocomplete="autocomplete" :required="required" :minlength="minlength" autocapitalize="off" autocorrect="off" spellcheck="false" />
      <button type="button" class="pw-toggle" :aria-label="shown ? 'Hide password' : 'Show password'" :aria-pressed="shown" :title="shown ? 'Hide password' : 'Show password'" @click="shown = !shown">
        <Icon :name="shown ? 'eye-off' : 'eye'" :size="18" />
      </button>
    </span>
    <small v-if="hint || $slots.default"><slot>{{ hint }}</slot></small>
  </label>
</template>
