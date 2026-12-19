<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { reveal } from '../directives/reveal'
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

const vReveal = reveal

const data = ref<PlansResponse | null>(null)
const loading = ref(true)
const failed = ref(false)
const selectedCycle = ref<BillingCycle>('monthly')

let controller: AbortController | null = null

const plans = computed(() => data.value?.plans ?? [])
const gstPercent = computed(() => data.value?.gstPercent ?? 0)
const signupEnabled = computed(() => data.value?.signupEnabled ?? false)
const billingNote = computed(() => cycleNote(selectedCycle.value))
const maxDiscount = computed(() =>
  Math.max(0, ...plans.value.map((plan) => cycleDiscount(plan, selectedCycle.value))),
)

/** The plan that gives the most members for the money. Unlimited plans win. */
const featuredCode = computed(() => {
  if (plans.value.length === 0) return ''
  let best = plans.value[0]
  let bestRatio = Number.POSITIVE_INFINITY
  for (const plan of plans.value) {
    const ratio =
      plan.maxMembers && plan.maxMembers > 0
        ? plan.monthlyPricePaise / plan.maxMembers
        : plan.monthlyPricePaise / 1_000_000
    if (ratio < bestRatio) {
      bestRatio = ratio
      best = plan
    }
  }
  return best.code
})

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
  <section id="pricing" class="section pricing-section" aria-labelledby="pricing-heading">
    <div class="container">
      <div class="section-head centered" v-reveal>
        <p class="section-kicker">Pricing</p>
        <h2 id="pricing-heading">Simple plans for your gym</h2>
        <p>Pick a billing cycle to see the per-month price. Prices are per gym, in Indian rupees, and GST is extra.</p>
      </div>

      <div v-if="loading" class="pricing-state" role="status">
        <span class="skeleton-line" aria-hidden="true"></span>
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
        <div class="billing-row" v-reveal>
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
          <p v-if="maxDiscount > 0" class="billing-save">Save up to {{ maxDiscount }}%</p>
        </div>

        <div class="plans-grid">
          <article
            v-for="(plan, index) in plans"
            :key="plan.code"
            class="plan"
            :class="{ featured: plan.code === featuredCode }"
            :aria-labelledby="`plan-${plan.code}`"
            v-reveal="index * 80"
          >
            <p v-if="plan.code === featuredCode" class="plan-badge">
              <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                <path d="m10 3 1.9 4.2 4.6.5-3.4 3.1.9 4.5-4-2.3-4 2.3.9-4.5L4.5 7.7l4.6-.5L10 3Z" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round" />
              </svg>
              Best value
            </p>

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
                class="btn"
                :class="{ primary: plan.code === featuredCode }"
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
