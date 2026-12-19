<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import Dialog from '../figma/Dialog.vue'
import Icon from '../figma/Icon.vue'
import { notify } from '../figma/notice'
import { field, primary } from '../figma/tokens'
import { api, can } from '../lib/api'
import { whatsapp } from '../lib/format'

/**
 * Prepares a WhatsApp reminder for a member and records it (`topic` workouts or payment).
 * Workout reminders count toward the trainer's follow-up score; payment reminders do not.
 */
const props = defineProps<{
  client: { id: string; name: string; phone: string; daysAway?: number; amountText?: string; suggestedMessage?: string } | null
  topic?: 'workouts' | 'payment'
}>()
const emit = defineEmits<{ close: []; sent: [] }>()
const message = ref('')
const logged = ref(false)
const payment = computed(() => props.topic === 'payment')
watch(
  () => props.client,
  (c) => {
    logged.value = false
    if (!c) return
    if (c.suggestedMessage) { message.value = c.suggestedMessage; return }
    const first = c.name.split(' ')[0]
    message.value = payment.value
      ? `Hi ${first}, a gentle reminder that your gym membership fee${c.amountText ? ` (${c.amountText})` : ''} is due. Please pay at the front desk or reply here. Thank you!`
      : `Hi ${first}, we haven't seen you at the gym${c.daysAway ? ` for ${c.daysAway} days` : ' lately'}. Your plan is ready, see you soon!`
  },
  { immediate: true },
)
const link = computed(() => (props.client ? whatsapp(props.client.phone, message.value) : '#'))
const blocked = computed(() => !can.writable() || (!payment.value && !can.coach()))

/** Opens WhatsApp with the message the person edited, and records that a workout reminder was sent. */
async function log() {
  if (!props.client || logged.value) return
  logged.value = true
  try {
    await api(`/members/${props.client.id}/reminders`, { body: { message: message.value, topic: props.topic ?? 'workouts' } })
    notify(`${payment.value ? 'Payment reminder' : 'Reminder'} recorded for ${props.client.name}.`)
    emit('sent')
  } catch {
    logged.value = false
  }
}
</script>

<template>
  <Dialog v-if="client" :title="`Remind ${client.name}`" @close="emit('close')">
    <div class="space-y-4">
      <p class="text-sm text-muted">{{ payment ? 'Send a payment reminder on WhatsApp. You can edit the message first.' : 'Send a workout reminder on WhatsApp. It is recorded and counts toward the follow-up score.' }}</p>
      <label class="block text-sm font-medium">Message
        <textarea v-model="message" :class="`${field} min-h-28 py-2`" rows="4" maxlength="500" />
      </label>
      <p v-if="logged" role="status" class="flex items-center gap-2 rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink"><Icon name="check" :size="16" />{{ payment ? 'Payment reminder recorded.' : 'Reminder recorded. It counts toward your follow-up score.' }}</p>
      <p v-if="blocked" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 px-3 py-2.5 text-sm leading-5 text-ink">You cannot send reminders right now.</p>
      <a v-else :class="`${primary} w-full`" :href="link" target="_blank" rel="noopener" @click="log"><Icon name="chat" :size="16" />Open WhatsApp and record reminder</a>
    </div>
  </Dialog>
</template>
