<script setup lang="ts">
import { reactive, ref } from 'vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Panel from '../components/Panel.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can, errorText } from '../lib/api'
import { toast } from '../lib/toast'
import { check, errorNotice, hint, infoNotice, input, labelCls, primary, textarea } from '../lib/ui'
import { useLoad } from '../lib/useLoad'

const settings = reactive<Record<string, any>>({})
// Edited in place, so it always loads fresh.
const { loading, error } = useLoad(async () => Object.assign(settings, await api('/platform/settings')), { fresh: true })
const editable = can.managePlatform()
const saving = ref('')
const SAVED: Record<string, string> = { billing: 'Billing rules saved', onboarding: 'Sign-up rules saved', features: 'Feature switches saved', company: 'Company details saved' }
const saveError = reactive<Record<string, string>>({})

async function save(key: string) {
  saving.value = key
  saveError[key] = ''
  try {
    Object.assign(settings, await api(`/platform/settings/${key}`, { method: 'PUT', body: settings[key] }))
    toast(SAVED[key] ?? 'Settings saved')
  } catch (e) {
    saveError[key] = errorText(e)
  } finally {
    saving.value = ''
  }
}

const TITLES = { billing: 'Billing', onboarding: 'Gym sign-up', features: 'Feature switches', company: 'Company details' }
const FEATURES = [
  ['onlinePayments', 'Online payments', 'Members pay gym fees in the app.'],
  ['qrCheckIn', 'QR check-in', 'Members scan a code at the front desk.'],
  ['classBooking', 'Class booking', 'Timetable, booking and waitlists.'],
  ['whatsappNotifications', 'WhatsApp notifications', 'Reminders sent over WhatsApp.'],
  ['smsNotifications', 'SMS notifications', 'Reminders sent by SMS.'],
]
</script>

<template>
  <PageHeader title="Platform settings" eyebrow="Configuration" icon="sliders" description="Rules that apply to every gym. Changes take effect immediately and are recorded in the activity log." />
  <p v-if="error" :class="errorNotice" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="max-w-[860px] space-y-4"><Skeleton kind="form" :rows="4" /><Skeleton kind="form" :rows="3" /></div>
  <div v-else class="max-w-[860px] space-y-4">
    <p v-if="!editable" :class="infoNotice"><Icon name="lock" :size="16" /><span>You can view these settings. Only a super admin can change them.</span></p>

    <form @submit.prevent="save('billing')"><Panel :title="TITLES.billing"><div class="space-y-4 p-4 sm:p-5">
      <fieldset :disabled="!editable" class="m-0 grid min-w-0 gap-4 border-0 p-0 sm:grid-cols-2">
        <label class="block"><span :class="labelCls">GST %</span><input v-model.number="settings.billing.gstPercent" :class="`${input} mt-1.5`" type="number" min="0" max="40" required /><small :class="hint">Added to every invoice.</small></label>
        <label class="block"><span :class="labelCls">Invoice number prefix</span><input v-model="settings.billing.invoicePrefix" :class="`${input} mt-1.5`" maxlength="8" required /><small :class="hint">Numbers look like {{ settings.billing.invoicePrefix }}/2026-27/0001.</small></label>
        <label class="block"><span :class="labelCls">Days to pay an invoice</span><input v-model.number="settings.billing.invoiceDueDays" :class="`${input} mt-1.5`" type="number" min="0" max="60" required /></label>
        <label class="block"><span :class="labelCls">Issue renewal invoice, days before</span><input v-model.number="settings.billing.renewalLeadDays" :class="`${input} mt-1.5`" type="number" min="0" max="30" required /></label>
        <label class="block"><span :class="labelCls">Past due, days</span><input v-model.number="settings.billing.pastDueDays" :class="`${input} mt-1.5`" type="number" min="0" max="60" required /><small :class="hint">Full access continues while unpaid.</small></label>
        <label class="block"><span :class="labelCls">Grace, days</span><input v-model.number="settings.billing.graceDays" :class="`${input} mt-1.5`" type="number" min="0" max="60" required /><small :class="hint">Read-only access, then the gym is suspended.</small></label>
      </fieldset>
      <p role="alert" v-if="saveError.billing" :class="errorNotice">{{ saveError.billing }}</p>
      <div v-if="editable" class="flex"><button :class="primary" :disabled="saving === 'billing'"><Icon name="check" :size="16" />Save billing</button></div>
    </div></Panel></form>

    <form @submit.prevent="save('onboarding')"><Panel :title="TITLES.onboarding"><div class="space-y-4 p-4 sm:p-5">
      <fieldset :disabled="!editable" class="m-0 min-w-0 space-y-4 border-0 p-0">
        <label :class="check"><input v-model="settings.onboarding.selfSignupEnabled" type="checkbox" class="mt-1 shrink-0" /><span><b>Allow gyms to sign up from the website</b><br /><span class="text-xs text-muted">When off, only platform staff can add gyms.</span></span></label>
        <label :class="check"><input v-model="settings.onboarding.requireApproval" type="checkbox" class="mt-1 shrink-0" /><span><b>Review each sign-up before it goes live</b><br /><span class="text-xs text-muted">When off, a gym that signs up is active at once and its trial starts.</span></span></label>
        <div class="grid gap-4 sm:grid-cols-2">
          <label class="block"><span :class="labelCls">Default plan code</span><input v-model="settings.onboarding.defaultPlanCode" :class="`${input} mt-1.5`" maxlength="40" /><small :class="hint">Used when a sign-up does not pick a plan.</small></label>
          <label class="block"><span :class="labelCls">Invite link valid for, days</span><input v-model.number="settings.onboarding.inviteExpiryDays" :class="`${input} mt-1.5`" type="number" min="1" max="30" required /></label>
        </div>
      </fieldset>
      <p role="alert" v-if="saveError.onboarding" :class="errorNotice">{{ saveError.onboarding }}</p>
      <div v-if="editable" class="flex"><button :class="primary" :disabled="saving === 'onboarding'"><Icon name="check" :size="16" />Save sign-up rules</button></div>
    </div></Panel></form>

    <form @submit.prevent="save('features')"><Panel :title="TITLES.features"><div class="space-y-4 p-4 sm:p-5">
      <p class="text-xs text-muted">Sent to the mobile apps at start-up. These features are not built yet: the switches are stored and delivered, ready for when they are.</p>
      <fieldset :disabled="!editable" class="m-0 min-w-0 space-y-2 border-0 p-0">
        <label v-for="[key, name, help] in FEATURES" :key="key" :class="check"><input v-model="settings.features[key]" type="checkbox" class="mt-1 shrink-0" /><span><b>{{ name }}</b><br /><span class="text-xs text-muted">{{ help }}</span></span></label>
      </fieldset>
      <p role="alert" v-if="saveError.features" :class="errorNotice">{{ saveError.features }}</p>
      <div v-if="editable" class="flex"><button :class="primary" :disabled="saving === 'features'"><Icon name="check" :size="16" />Save switches</button></div>
    </div></Panel></form>

    <form @submit.prevent="save('company')"><Panel :title="TITLES.company"><div class="space-y-4 p-4 sm:p-5">
      <p class="text-xs text-muted">Fitcheq's own details, for invoices and support contacts.</p>
      <fieldset :disabled="!editable" class="m-0 grid min-w-0 gap-4 border-0 p-0 sm:grid-cols-2">
        <label class="block"><span :class="labelCls">Legal name</span><input v-model="settings.company.legalName" :class="`${input} mt-1.5`" maxlength="200" /></label>
        <label class="block"><span :class="labelCls">GSTIN</span><input v-model="settings.company.gstin" :class="`${input} mt-1.5`" maxlength="15" /></label>
        <label class="block"><span :class="labelCls">Support email</span><input v-model="settings.company.supportEmail" :class="`${input} mt-1.5`" type="email" /></label>
        <label class="block"><span :class="labelCls">Support phone</span><input v-model="settings.company.supportPhone" :class="`${input} mt-1.5`" maxlength="20" /></label>
        <label class="block sm:col-span-2"><span :class="labelCls">Address</span><textarea v-model="settings.company.address" :class="`${textarea} mt-1.5`" maxlength="500"></textarea></label>
      </fieldset>
      <p role="alert" v-if="saveError.company" :class="errorNotice">{{ saveError.company }}</p>
      <div v-if="editable" class="flex"><button :class="primary" :disabled="saving === 'company'"><Icon name="check" :size="16" />Save company details</button></div>
    </div></Panel></form>
  </div>
</template>
