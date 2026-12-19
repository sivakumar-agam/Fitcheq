<script setup lang="ts">
import { reactive, ref } from 'vue'
import Icon from '../components/Icon.vue'
import PageHeader from '../components/PageHeader.vue'
import Skeleton from '../components/Skeleton.vue'
import { api, can, errorText } from '../lib/api'
import { toast } from '../lib/toast'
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
  <p v-if="error" class="notice danger" role="alert">{{ error }}</p>
  <div v-else-if="loading" class="stack" style="max-width: 860px"><Skeleton kind="form" :rows="4" /><Skeleton kind="form" :rows="3" /></div>
  <div v-else class="stack" style="max-width: 860px">
    <p v-if="!editable" class="notice with-icon"><Icon name="lock" :size="16" /><span>You can view these settings. Only a super admin can change them.</span></p>

    <form class="card stack" @submit.prevent="save('billing')">
      <h2 class="card-title"><Icon name="receipt" />Billing</h2>
      <fieldset :disabled="!editable" class="form-grid plain">
        <label class="field"><span>GST %</span><input v-model.number="settings.billing.gstPercent" class="input" type="number" min="0" max="40" required /><small>Added to every invoice.</small></label>
        <label class="field"><span>Invoice number prefix</span><input v-model="settings.billing.invoicePrefix" class="input" maxlength="8" required /><small>Numbers look like {{ settings.billing.invoicePrefix }}/2026-27/0001.</small></label>
        <label class="field"><span>Days to pay an invoice</span><input v-model.number="settings.billing.invoiceDueDays" class="input" type="number" min="0" max="60" required /></label>
        <label class="field"><span>Issue renewal invoice, days before</span><input v-model.number="settings.billing.renewalLeadDays" class="input" type="number" min="0" max="30" required /></label>
        <label class="field"><span>Past due, days</span><input v-model.number="settings.billing.pastDueDays" class="input" type="number" min="0" max="60" required /><small>Full access continues while unpaid.</small></label>
        <label class="field"><span>Grace, days</span><input v-model.number="settings.billing.graceDays" class="input" type="number" min="0" max="60" required /><small>Read-only access, then the gym is suspended.</small></label>
      </fieldset>
      <p v-if="saveError.billing" class="notice danger">{{ saveError.billing }}</p>
      <div v-if="editable" class="row"><button class="btn primary" :disabled="saving === 'billing'"><Icon name="check" :size="16" />Save billing</button></div>
    </form>

    <form class="card stack" @submit.prevent="save('onboarding')">
      <h2 class="card-title"><Icon name="user-plus" />Gym sign-up</h2>
      <fieldset :disabled="!editable" class="stack plain">
        <label class="check"><input v-model="settings.onboarding.selfSignupEnabled" type="checkbox" /><span><b>Allow gyms to sign up from the website</b><br /><span class="muted small">When off, only platform staff can add gyms.</span></span></label>
        <label class="check"><input v-model="settings.onboarding.requireApproval" type="checkbox" /><span><b>Review each sign-up before it goes live</b><br /><span class="muted small">When off, a gym that signs up is active at once and its trial starts.</span></span></label>
        <div class="form-grid">
          <label class="field"><span>Default plan code</span><input v-model="settings.onboarding.defaultPlanCode" class="input" maxlength="40" /><small>Used when a sign-up does not pick a plan.</small></label>
          <label class="field"><span>Invite link valid for, days</span><input v-model.number="settings.onboarding.inviteExpiryDays" class="input" type="number" min="1" max="30" required /></label>
        </div>
      </fieldset>
      <p v-if="saveError.onboarding" class="notice danger">{{ saveError.onboarding }}</p>
      <div v-if="editable" class="row"><button class="btn primary" :disabled="saving === 'onboarding'"><Icon name="check" :size="16" />Save sign-up rules</button></div>
    </form>

    <form class="card stack" @submit.prevent="save('features')">
      <div><h2 class="card-title"><Icon name="power" />Feature switches</h2><p class="muted small">Sent to the mobile apps at start-up. These features are not built yet: the switches are stored and delivered, ready for when they are.</p></div>
      <fieldset :disabled="!editable" class="stack-sm plain">
        <label v-for="[key, name, help] in FEATURES" :key="key" class="check"><input v-model="settings.features[key]" type="checkbox" /><span><b>{{ name }}</b><br /><span class="muted small">{{ help }}</span></span></label>
      </fieldset>
      <p v-if="saveError.features" class="notice danger">{{ saveError.features }}</p>
      <div v-if="editable" class="row"><button class="btn primary" :disabled="saving === 'features'"><Icon name="check" :size="16" />Save switches</button></div>
    </form>

    <form class="card stack" @submit.prevent="save('company')">
      <div><h2 class="card-title"><Icon name="building" />Company details</h2><p class="muted small">Fitcheq's own details, for invoices and support contacts.</p></div>
      <fieldset :disabled="!editable" class="form-grid plain">
        <label class="field"><span>Legal name</span><input v-model="settings.company.legalName" class="input" maxlength="200" /></label>
        <label class="field"><span>GSTIN</span><input v-model="settings.company.gstin" class="input" maxlength="15" /></label>
        <label class="field"><span>Support email</span><input v-model="settings.company.supportEmail" class="input" type="email" /></label>
        <label class="field"><span>Support phone</span><input v-model="settings.company.supportPhone" class="input" maxlength="20" /></label>
        <label class="field wide"><span>Address</span><textarea v-model="settings.company.address" class="input" maxlength="500"></textarea></label>
      </fieldset>
      <p v-if="saveError.company" class="notice danger">{{ saveError.company }}</p>
      <div v-if="editable" class="row"><button class="btn primary" :disabled="saving === 'company'"><Icon name="check" :size="16" />Save company details</button></div>
    </form>
  </div>
</template>
