<script setup lang="ts">
import { RouterLink } from 'vue-router'
import FeatureIcon from '../components/FeatureIcon.vue'
import PricingSection from '../components/PricingSection.vue'

const steps = [
  {
    title: 'Trainer plans the day',
    text: 'Your trainer opens a member, sets their meals and workout for the day, and saves. The plan reaches the member’s app straight away.',
  },
  {
    title: 'Member ticks meals and workout',
    text: 'Members see today’s plan in the app and tick each meal and workout as they finish it. No paper sheets or WhatsApp reminders.',
  },
  {
    title: 'Owner sees who needs a nudge',
    text: 'The owner view shows who is on track, who has been away, and whose fees are due, so you know who to follow up with.',
  },
]

const features: { icon: 'plan' | 'tracking' | 'followup' | 'fees' | 'apps' | 'dashboard'; title: string; text: string }[] = [
  {
    icon: 'plan',
    title: 'Diet and workout plans',
    text: 'Trainers build daily meal and workout plans for each member, so every member knows what to eat and train today.',
  },
  {
    icon: 'tracking',
    title: 'Daily tracking',
    text: 'Members tick off meals and workouts in the app. Trainers see the day’s progress without asking for updates.',
  },
  {
    icon: 'followup',
    title: 'Follow-up score for trainers',
    text: 'Each member gets a simple score, so trainers can see who is keeping up and who has gone quiet and needs a call.',
  },
  {
    icon: 'fees',
    title: 'Fee tracking and renewals',
    text: 'Keep fees due, part payments and renewal dates in one list. See who to collect from before the month ends.',
  },
  {
    icon: 'apps',
    title: 'Member and trainer apps',
    text: 'One app for members to follow their plan, and one for trainers to plan the day and check who has completed it.',
  },
  {
    icon: 'dashboard',
    title: 'Owner dashboard',
    text: 'See who is on track, who is away and which fees are due across your gym, from your phone or laptop.',
  },
]

const faqs = [
  {
    q: 'How do trainers plan each member’s day?',
    a: 'Trainers open a member’s profile, set their meals and workout for the day, and save. The plan appears in the member’s app right away.',
  },
  {
    q: 'What do members see in the app?',
    a: 'Members see today’s meals and workout, with a simple tick for each item. They only see their own plan.',
  },
  {
    q: 'How does the follow-up score work?',
    a: 'Trainers get a simple score for each member, so they can see who is on track and who needs a call without opening every profile.',
  },
  {
    q: 'Can I track fees and renewals?',
    a: 'Yes. Your owner view lists fees due and upcoming renewals, so you know which members to follow up with and when.',
  },
  {
    q: 'What happens after I send the sign-up form?',
    a: 'Our team reviews your gym details and sends you an invite link to set up your gym. The free trial length is shown on each plan.',
  },
]
</script>

<template>
  <section class="hero" aria-labelledby="hero-heading">
    <div class="container hero-inner">
      <div class="hero-copy">
        <p class="eyebrow">Gym management for Indian gyms</p>
        <h1 id="hero-heading">Run your gym on one simple app.</h1>
        <p class="hero-lead">
          Fitcheq helps your trainers plan each member’s daily meals and workout, lets members tick them off, and
          shows you who is on track, who is away and whose fees are due.
        </p>
        <div class="hero-actions">
          <RouterLink class="btn primary lg" to="/signup">Start free trial</RouterLink>
          <RouterLink class="btn lg" :to="{ path: '/', hash: '#pricing' }">See pricing</RouterLink>
        </div>
        <p class="hero-note">Built for Indian gyms. Prices in ₹, GST extra.</p>
      </div>

      <div class="hero-visual">
        <svg
          viewBox="0 0 480 400"
          role="img"
          aria-label="A member’s daily meal and workout plan on a phone, with an owner view showing who is on track, who needs follow-up and whose fees are due."
        >
          <defs>
            <filter id="hero-shadow" x="-25%" y="-25%" width="150%" height="150%">
              <feDropShadow dx="0" dy="6" stdDeviation="8" flood-color="#000000" flood-opacity="0.14" />
            </filter>
          </defs>

          <circle cx="292" cy="194" r="158" fill="var(--selected)" />
          <circle cx="430" cy="72" r="14" fill="var(--primary)" opacity="0.85" />
          <circle cx="62" cy="86" r="8" fill="var(--primary)" opacity="0.7" />

          <!-- Phone -->
          <rect x="170" y="24" width="184" height="352" rx="32" fill="var(--surface)" stroke="var(--border)" stroke-width="2.5" filter="url(#hero-shadow)" />
          <rect x="181" y="38" width="162" height="324" rx="22" fill="var(--bg)" />
          <rect x="236" y="46" width="52" height="6" rx="3" fill="var(--border)" />

          <text x="197" y="84" font-size="15" font-weight="700" fill="var(--text)">Today</text>
          <text x="197" y="100" font-size="10" fill="var(--text-2)">Meals and workout</text>

          <!-- Breakfast -->
          <rect x="193" y="112" width="138" height="48" rx="10" fill="var(--surface)" stroke="var(--divider)" stroke-width="1" />
          <text x="205" y="132" font-size="11" font-weight="700" fill="var(--text)">Breakfast</text>
          <text x="205" y="147" font-size="9.5" fill="var(--text-2)">Poha and eggs</text>
          <circle cx="316" cy="136" r="9" fill="var(--success-soft)" />
          <path d="m311.5 136 3 3 5.5-6" fill="none" stroke="var(--success)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />

          <!-- Lunch -->
          <rect x="193" y="168" width="138" height="48" rx="10" fill="var(--surface)" stroke="var(--divider)" stroke-width="1" />
          <text x="205" y="188" font-size="11" font-weight="700" fill="var(--text)">Lunch</text>
          <text x="205" y="203" font-size="9.5" fill="var(--text-2)">Dal, rice and salad</text>
          <circle cx="316" cy="192" r="9" fill="var(--success-soft)" />
          <path d="m311.5 192 3 3 5.5-6" fill="none" stroke="var(--success)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />

          <!-- Workout -->
          <rect x="193" y="224" width="138" height="48" rx="10" fill="var(--surface)" stroke="var(--divider)" stroke-width="1" />
          <text x="205" y="244" font-size="11" font-weight="700" fill="var(--text)">Workout</text>
          <text x="205" y="259" font-size="9.5" fill="var(--text-2)">Chest and triceps</text>
          <circle cx="316" cy="248" r="9" fill="var(--bg)" stroke="var(--border)" stroke-width="1.5" />

          <!-- Progress -->
          <rect x="197" y="290" width="130" height="6" rx="3" fill="var(--divider)" />
          <rect x="197" y="290" width="86" height="6" rx="3" fill="var(--primary)" />
          <text x="197" y="312" font-size="9.5" fill="var(--text-2)">2 of 3 done today</text>

          <!-- Bottom dots -->
          <circle cx="215" cy="338" r="4" fill="var(--primary)" />
          <circle cx="262" cy="338" r="4" fill="var(--divider)" />
          <circle cx="309" cy="338" r="4" fill="var(--divider)" />

          <!-- Owner view card -->
          <rect x="8" y="186" width="168" height="108" rx="14" fill="var(--surface)" stroke="var(--divider)" stroke-width="2" filter="url(#hero-shadow)" />
          <text x="24" y="210" font-size="11" font-weight="700" fill="var(--text)">Owner view</text>
          <circle cx="29" cy="232" r="4" fill="var(--success)" />
          <text x="40" y="236" font-size="10.5" fill="var(--text-2)">On track</text>
          <circle cx="29" cy="253" r="4" fill="var(--warning)" />
          <text x="40" y="257" font-size="10.5" fill="var(--text-2)">Needs follow-up</text>
          <circle cx="29" cy="274" r="4" fill="var(--danger)" />
          <text x="40" y="278" font-size="10.5" fill="var(--text-2)">Fees due</text>

          <!-- Floating pill -->
          <rect x="330" y="104" width="138" height="42" rx="21" fill="var(--surface)" stroke="var(--divider)" stroke-width="2" filter="url(#hero-shadow)" />
          <circle cx="351" cy="125" r="5" fill="var(--primary)" />
          <text x="363" y="129" font-size="11" font-weight="600" fill="var(--text)">Plan shared</text>
        </svg>
      </div>
    </div>
  </section>

  <section id="how-it-works" class="section sunken" aria-labelledby="how-heading">
    <div class="container">
      <div class="section-head">
        <p class="section-kicker">How it works</p>
        <h2 id="how-heading">Three steps, every day</h2>
        <p>From the trainer’s plan to the member’s phone to your owner view, the whole day sits in one place.</p>
      </div>

      <ol class="steps">
        <li v-for="(step, index) in steps" :key="step.title" class="step">
          <span class="step-number" aria-hidden="true">{{ index + 1 }}</span>
          <h3>{{ step.title }}</h3>
          <p>{{ step.text }}</p>
        </li>
      </ol>
    </div>
  </section>

  <section id="features" class="section" aria-labelledby="features-heading">
    <div class="container">
      <div class="section-head">
        <p class="section-kicker">Features</p>
        <h2 id="features-heading">Everything your gym needs to run the day</h2>
        <p>No extra tools to connect. Plans, tracking, fees and follow-ups live in the same place.</p>
      </div>

      <div class="features-grid">
        <article v-for="feature in features" :key="feature.title" class="feature">
          <span class="feature-icon" aria-hidden="true">
            <FeatureIcon :name="feature.icon" />
          </span>
          <h3>{{ feature.title }}</h3>
          <p>{{ feature.text }}</p>
        </article>
      </div>
    </div>
  </section>

  <PricingSection />

  <section id="faq" class="section" aria-labelledby="faq-heading">
    <div class="container">
      <div class="section-head">
        <p class="section-kicker">FAQ</p>
        <h2 id="faq-heading">Common questions</h2>
        <p>Short answers for gym owners and trainers getting started with Fitcheq.</p>
      </div>

      <div class="faq">
        <details v-for="item in faqs" :key="item.q">
          <summary>{{ item.q }}</summary>
          <p class="answer">{{ item.a }}</p>
        </details>
      </div>
    </div>
  </section>
</template>
