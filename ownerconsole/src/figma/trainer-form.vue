<script setup lang="ts">
import { button, primary } from './tokens'
import { fieldClass, formOf } from './trainer-ui'
import { certificationOf, experienceOf, hoursOf, phoneLabel, specialtyOf } from './trainer-model'

/** The prototype's TrainerProfileForm (edit dialog body). */
const props = defineProps<{ profile: Record<string, any>; busy?: boolean; error?: string; extraFields: boolean }>()
const emit = defineEmits<{ save: [data: FormData]; remove: [] }>()
const fields = [
  { name: 'name', label: 'Full name', type: 'text', placeholder: 'e.g. Priya Raman', value: props.profile.name },
  { name: 'specialty', label: 'Specialty', type: 'text', placeholder: 'e.g. Fat loss and nutrition', value: specialtyOf(props.profile) },
  { name: 'mobile', label: 'Mobile number', type: 'tel', placeholder: 'e.g. +91 90000 00000', value: phoneLabel(props.profile.phone), disabled: true },
  { name: 'experience', label: 'Years of experience', type: 'number', placeholder: 'e.g. 5', value: experienceOf(props.profile), extra: true },
  { name: 'certification', label: 'Certification', type: 'text', placeholder: 'e.g. ACE CPT', value: certificationOf(props.profile), extra: true },
  { name: 'hours', label: 'Floor hours', type: 'text', placeholder: 'e.g. 6–10 am, 5–8 pm', value: hoursOf(props.profile), extra: true },
]
</script>

<template>
  <form class="space-y-4" @submit.prevent="emit('save', formOf($event))">
    <p class="text-sm text-muted">Profile changes are saved to your gym and shown to the trainer’s clients.</p>
    <div class="grid gap-3 sm:grid-cols-2">
      <label v-for="f in fields" :key="f.name" class="block min-w-0 text-sm font-semibold">{{ f.label }}<input :name="f.name" :type="f.type" :required="f.name === 'name'" :pattern="f.name === 'name' ? '.*\\S.*' : undefined" :min="f.type === 'number' ? 0 : undefined" :disabled="f.disabled || (f.extra && !extraFields)" :value="f.value" :placeholder="f.placeholder" :title="f.disabled ? 'The mobile number is their sign-in and cannot be changed here' : undefined" :class="`${fieldClass} disabled:opacity-60`" /></label>
    </div>
    <label class="block text-sm font-semibold">Short bio<textarea name="bio" rows="3" maxlength="280" :value="profile.bio ?? ''" :class="`${fieldClass} resize-y py-2.5 text-sm`" /></label>
    <p class="border-t border-edge pt-3 text-sm text-muted">Password resets are done with a new invite link from the staff list below.</p>
    <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ error }}</p>
    <div class="flex flex-wrap gap-2"><button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`">{{ busy ? 'Saving…' : 'Save changes' }}</button><button v-if="profile.active" type="button" :class="`${button} text-gold`" @click="emit('remove')">Remove trainer</button></div>
  </form>
</template>
