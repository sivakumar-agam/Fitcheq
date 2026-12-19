<script setup lang="ts">
import { computed, ref } from 'vue'
import { api, can } from '../lib/api'
import { whatsapp } from '../lib/format'
import Dialog from './Dialog.vue'
import MIcon from './MIcon.vue'
import { notify } from './notice'
import { primary } from './tokens'

/** The prototype's "Payment reminder": a WhatsApp message about the membership fee, recorded when the role may record reminders. */
const props = defineProps<{ member: { id: string; name: string; phone: string } }>()
const emit = defineEmits<{ close: []; sent: [] }>()
const message = ref(`Hi ${props.member.name.split(' ')[0]}, a quick reminder to review your gym membership payment.`)
const logged = ref(false)
const link = computed(() => whatsapp(props.member.phone, message.value))
async function log() {
  if (logged.value || !can.coach() || !can.writable()) return
  logged.value = true
  try {
    await api(`/members/${props.member.id}/reminders`, { body: { message: message.value, topic: 'payment' } })
    notify(`Reminder recorded for ${props.member.name}.`)
    emit('sent')
  } catch { logged.value = false }
}
</script>

<template>
  <Dialog :title="`Payment reminder`" @close="emit('close')">
    <div class="space-y-4">
      <p class="text-sm text-muted">Send {{ member.name }} a payment reminder on WhatsApp. You can edit the message first.</p>
      <label class="block text-sm font-semibold">Message draft<textarea v-model="message" rows="4" maxlength="500" class="mt-1.5 block min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-3 py-2.5 text-sm text-ink" /></label>
      <p v-if="logged" class="flex items-center gap-2 text-sm text-gold"><MIcon name="check" :size="16" />Reminder recorded.</p>
      <a :class="primary" :href="link" target="_blank" rel="noopener" @click="log"><MIcon name="chat" :size="16" />Open WhatsApp</a>
    </div>
  </Dialog>
</template>
