<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import {
  billingCycles,
  cycleDiscount,
  cycleNote,
  fetchPlans,
  formatRupees,
  limitLabel,
  monthlyPriceFor,
  type BillingCycle,
  type Plan,
  type PlansResponse,
} from '../lib/api'

const data = ref<PlansResponse | null>(null)
const loading = ref(true)
const failed = ref(false)
const selectedCycle = ref<BillingCycle>('monthly')

let controller: AbortController | null = null

const plans = computed(() => data.value?.plans ?? [])
const gstPercent = computed(() => data.value?.gstPercent ?? 0)
const signupEnabled = computed(() => data.value?.signupEnabled ?? false)
const billingNote = computed(() => cycleNote(selectedCycle.value))

function priceFor(plan: Plan): number {
  return monthlyPriceFor(plan, selectedCycle.value)
}

function discountFor(plan: Plan): number {
  return cycleDiscount(plan, selectedCycle.value)
}

async function load(): Promise<void> {
  controller?.abort()
  const current = new AbortController()
  controller = current
  loading.value = true
  failed.value = false
  try {
    data.value = await fetchPlans(current.signal)
  } catch {
    if (!current.signal.aborted) {
      failed.value = true
      data.value = null
    }
  } finally {
    if (controller === current) loading.value = false
  }
}

onMounted(load)
onBeforeUnmount(() => controller?.abort())
</script>

<template>
  <section id="pricing" class="section sunken" aria-labelledby="pricing-heading">
    <div class="container">
      <div class="section-head">
        <p class="section-kicker">Pricing</p>
        <h2 id="pricing-heading">Simple plans for your gym</h2>
        <p>Pick a billing cycle to see the per-month price. Prices are per gym, in Indian rupees, and GST is extra.</p>
      </div>

      <div v-if="loading" class="pricing-state" role="status">
        <p>Loading plans…</p>
      </div>

      <div v-else-if="failed" class="pricing-state" role="alert">
        <p>Prices could not be loaded. Please try again.</p>
        <button class="btn" type="button" @click="load">Try again</button>
      </div>

      <div v-else-if="plans.length === 0" class="pricing-state">
        <p>No plans are available right now. Please check back soon.</p>
      </div>

      <template v-else>
        <div class="billing-toggle" role="group" aria-label="Billing cycle">
          <button
            v-for="option in billingCycles"
            :key="option.value"
            type="button"
            :aria-pressed="selectedCycle === option.value"
            @click="selectedCycle = option.value"
          >
            {{ option.label }}
          </button>
        </div>

        <div class="plans-grid">
          <article v-for="plan in plans" :key="plan.code" class="plan" :aria-labelledby="`plan-${plan.code}`">
            <h3 :id="`plan-${plan.code}`">{{ plan.name }}</h3>
            <p class="plan-description">{{ plan.description }}</p>

            <p class="plan-price">
              <span class="amount">{{ formatRupees(priceFor(plan)) }}</span>
              <span class="per">/ month</span>
            </p>
            <p class="plan-tax">+ {{ gstPercent }}% GST</p>
            <p v-if="discountFor(plan) > 0" class="plan-save">Save {{ discountFor(plan) }}% vs monthly</p>
            <p class="plan-cycle">Billed {{ billingNote }}</p>
            <p class="plan-setup">
              {{ plan.setupFeePaise > 0 ? `One-time setup fee ${formatRupees(plan.setupFeePaise)}` : 'No setup fee' }}
            </p>
            <p class="plan-trial">
              {{ plan.trialDays > 0 ? `${plan.trialDays}-day free trial` : 'No free trial' }}
            </p>

            <ul>
              <li class="limit">
                <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                  <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
                {{ limitLabel(plan.maxMembers, 'member', 'members') }}
              </li>
              <li class="limit">
                <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                  <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
                {{ limitLabel(plan.maxBranches, 'branch', 'branches') }}
              </li>
              <li class="limit">
                <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                  <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
                {{ limitLabel(plan.maxStaff, 'staff member', 'staff members') }}
              </li>
              <li v-for="feature in plan.features" :key="feature">
                <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                  <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
                {{ feature }}
              </li>
            </ul>

            <div class="plan-cta">
              <RouterLink
                v-if="signupEnabled"
                class="btn primary"
                :to="{ path: '/signup', query: { plan: plan.code } }"
              >
                Start free trial
              </RouterLink>
              <p v-else class="closed-note">Sign-ups are closed. Contact us.</p>
            </div>
          </article>
        </div>
      </template>
    </div>
  </section>
</template>
