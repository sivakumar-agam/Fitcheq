<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { API_URL, readErrorMessage } from '../lib/api'

const route = useRoute()
const router = useRouter()

const form = reactive({
  gymName: '',
  city: '',
  ownerName: '',
  phone: '',
  email: '',
  agree: false,
})

const fieldErrors = ref<Record<string, string>>({})
const serverErrors = ref<string[]>([])
const sending = ref(false)

const selectedPlanCode = computed(() => {
  const plan = route.query.plan
  return typeof plan === 'string' ? plan.trim() : ''
})

function normalizePhone(value: string): string {
  return value
    .replace(/[\s-]/g, '')
    .replace(/^(\+91|91|0)(?=\d{10}$)/, '')
}

function validate(): boolean {
  const errors: Record<string, string> = {}

  if (!form.gymName.trim()) errors.gymName = 'Enter your gym name.'
  if (!form.city.trim()) errors.city = 'Enter your city.'
  if (!form.ownerName.trim()) errors.ownerName = 'Enter the owner’s name.'

  const phone = normalizePhone(form.phone.trim())
  if (!phone) errors.phone = 'Enter your mobile number.'
  else if (!/^[6-9]\d{9}$/.test(phone)) errors.phone = 'Enter a valid 10-digit Indian mobile number.'

  const email = form.email.trim()
  if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    errors.email = 'Enter a valid email address, or leave this blank.'
  }

  if (!form.agree) errors.agree = 'Please agree to the Terms and the Privacy Policy to continue.'

  fieldErrors.value = errors
  return Object.keys(errors).length === 0
}

async function submit(): Promise<void> {
  if (sending.value) return
  serverErrors.value = []
  if (!validate()) return

  const payload: {
    gymName: string
    city: string
    ownerName: string
    phone: string
    email?: string
    planCode?: string
  } = {
    gymName: form.gymName.trim(),
    city: form.city.trim(),
    ownerName: form.ownerName.trim(),
    phone: normalizePhone(form.phone.trim()),
  }

  const email = form.email.trim()
  if (email) payload.email = email
  if (selectedPlanCode.value) payload.planCode = selectedPlanCode.value

  sending.value = true
  try {
    const response = await fetch(`${API_URL}/public/signup`, {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload),
    })

    if (!response.ok) {
      let body: unknown = null
      try {
        body = await response.json()
      } catch {
        body = null
      }
      serverErrors.value = readErrorMessage(body, 'Your sign-up could not be sent. Please try again.')
      return
    }

    await router.push({ name: 'thanks' })
  } catch {
    serverErrors.value = ['Could not reach the server. Check your connection and try again.']
  } finally {
    sending.value = false
  }
}
</script>

<template>
  <section class="form-page" aria-labelledby="signup-heading">
    <div class="container">
      <div class="form-page-head">
        <h1 id="signup-heading">Start your gym on Fitcheq</h1>
        <p>Tell us about your gym. Our team will review the details and send you an invite link to set up your account.</p>
      </div>

      <form class="form-card" novalidate @submit.prevent="submit">
        <div v-if="serverErrors.length" class="form-errors" role="alert">
          <p>We could not send your sign-up:</p>
          <ul>
            <li v-for="message in serverErrors" :key="message">{{ message }}</li>
          </ul>
        </div>

        <p v-if="selectedPlanCode" class="selected-plan">
          Selected plan: <strong>{{ selectedPlanCode }}</strong>
        </p>

        <div class="form-grid">
          <div class="field">
            <label for="gymName">Gym name</label>
            <input
              id="gymName"
              v-model="form.gymName"
              class="input"
              type="text"
              name="gymName"
              autocomplete="organization"
              maxlength="120"
              required
              :aria-invalid="Boolean(fieldErrors.gymName)"
              :aria-describedby="fieldErrors.gymName ? 'gymName-error' : undefined"
            />
            <p v-if="fieldErrors.gymName" id="gymName-error" class="hint error">{{ fieldErrors.gymName }}</p>
          </div>

          <div class="field">
            <label for="city">City</label>
            <input
              id="city"
              v-model="form.city"
              class="input"
              type="text"
              name="city"
              autocomplete="address-level2"
              maxlength="80"
              required
              :aria-invalid="Boolean(fieldErrors.city)"
              :aria-describedby="fieldErrors.city ? 'city-error' : undefined"
            />
            <p v-if="fieldErrors.city" id="city-error" class="hint error">{{ fieldErrors.city }}</p>
          </div>

          <div class="field">
            <label for="ownerName">Owner name</label>
            <input
              id="ownerName"
              v-model="form.ownerName"
              class="input"
              type="text"
              name="ownerName"
              autocomplete="name"
              maxlength="120"
              required
              :aria-invalid="Boolean(fieldErrors.ownerName)"
              :aria-describedby="fieldErrors.ownerName ? 'ownerName-error' : undefined"
            />
            <p v-if="fieldErrors.ownerName" id="ownerName-error" class="hint error">{{ fieldErrors.ownerName }}</p>
          </div>

          <div class="field">
            <label for="phone">Mobile number</label>
            <input
              id="phone"
              v-model="form.phone"
              class="input"
              type="tel"
              name="phone"
              inputmode="tel"
              autocomplete="tel"
              maxlength="16"
              required
              :aria-invalid="Boolean(fieldErrors.phone)"
              :aria-describedby="fieldErrors.phone ? 'phone-error' : 'phone-hint'"
            />
            <p v-if="fieldErrors.phone" id="phone-error" class="hint error">{{ fieldErrors.phone }}</p>
            <p v-else id="phone-hint" class="hint">10-digit Indian mobile number, starting with 6, 7, 8 or 9.</p>
          </div>

          <div class="field wide">
            <label for="email">Email (optional)</label>
            <input
              id="email"
              v-model="form.email"
              class="input"
              type="email"
              name="email"
              autocomplete="email"
              maxlength="200"
              :aria-invalid="Boolean(fieldErrors.email)"
              :aria-describedby="fieldErrors.email ? 'email-error' : 'email-hint'"
            />
            <p v-if="fieldErrors.email" id="email-error" class="hint error">{{ fieldErrors.email }}</p>
            <p v-else id="email-hint" class="hint">We will send the invite link to your phone number. Add an email if you want a copy.</p>
          </div>
        </div>

        <div class="consent">
          <label class="check" for="agree">
            <input
              id="agree"
              v-model="form.agree"
              type="checkbox"
              name="agree"
              required
              :aria-invalid="Boolean(fieldErrors.agree)"
              :aria-describedby="fieldErrors.agree ? 'agree-error' : undefined"
            />
            <span>
              I agree to the
              <RouterLink to="/terms" target="_blank" rel="noopener">Terms</RouterLink>
              and the
              <RouterLink to="/privacy" target="_blank" rel="noopener">Privacy Policy</RouterLink>
            </span>
          </label>
          <p v-if="fieldErrors.agree" id="agree-error" class="hint error">{{ fieldErrors.agree }}</p>
          <p v-else class="hint">We use these details only to set up your gym. See the <RouterLink to="/data-policy" target="_blank" rel="noopener">data policy</RouterLink>.</p>
        </div>

        <div class="form-actions">
          <button class="btn primary lg" type="submit" :disabled="sending" :aria-busy="sending">
            {{ sending ? 'Sending…' : 'Send sign-up request' }}
          </button>
        </div>

        <p class="form-foot">
          Already have an invite? Use the link our team sent you.
          <RouterLink to="/">Back to home</RouterLink>
        </p>
      </form>
    </div>
  </section>
</template>
