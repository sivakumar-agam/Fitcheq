<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import AppDialog from './AppDialog.vue'
import Icon from './Icon.vue'
import { api, can } from '../lib/api'
import { whatsapp } from '../lib/format'
import { toast } from '../lib/toast'

const props = defineProps<{ client: { id: string; name: string; phone: string; daysAway?: number } | null }>()
const emit = defineEmits<{ close: []; sent: [] }>()
const message = ref('')
const logged = ref(false)
watch(
  () => props.client,
  (c) => {
    logged.value = false
    if (c) message.value = `Hi ${c.name.split(' ')[0]}, we haven't seen you at the gym${c.daysAway ? ` for ${c.daysAway} days` : ' lately'}. Your plan is ready, see you soon!`
  },
)
const link = computed(() => (props.client ? whatsapp(props.client.phone, message.value) : '#'))

/** Opens WhatsApp with the message the trainer edited, and records that a reminder was sent. */
async function log() {
  if (!props.client || logged.value) return
  logged.value = true
  try {
    await api(`/members/${props.client.id}/reminders`, { body: { message: message.value } })
    toast('Reminder recorded')
    emit('sent')
  } catch {
    logged.value = false
  }
}
</script>

<template>
  <AppDialog v-if="client" open :title="`Remind ${client.name}`" @close="emit('close')">
    <label class="field">
      <span>Message</span>
      <textarea v-model="message" class="input" rows="4" maxlength="500"></textarea>
      <small>You can edit this before sending.</small>
    </label>
    <p v-if="logged" class="notice success with-icon"><Icon name="check" :size="16" /><span>Reminder recorded. It counts toward your follow-up score.</span></p>
    <p v-if="!can.coach() || !can.writable()" class="notice warning with-icon"><Icon name="lock" :size="16" /><span>You cannot record reminders right now.</span></p>
    <a v-else class="btn primary" :href="link" target="_blank" rel="noopener" @click="log"><Icon name="send" :size="16" />Open WhatsApp and record reminder</a>
  </AppDialog>
</template>
