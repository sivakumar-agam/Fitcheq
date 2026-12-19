<script setup lang="ts">
import { RouterLink } from 'vue-router'
import FeatureIcon from '../components/FeatureIcon.vue'
import PricingSection from '../components/PricingSection.vue'
import { reveal } from '../directives/reveal'

const vReveal = reveal

const steps = [
  {
    role: 'Trainer',
    title: 'Trainer plans the day',
    text: 'Your trainer opens a member, sets their meals and workout for the day, and saves. The plan reaches the member’s app straight away.',
  },
  {
    role: 'Member',
    title: 'Member ticks meals and workout',
    text: 'Members see today’s plan in the app and tick each meal and workout as they finish it. No paper sheets or WhatsApp reminders.',
  },
  {
    role: 'Owner',
    title: 'Owner sees who needs a nudge',
    text: 'The owner view shows who is on track, who has been away, and whose fees are due, so you know who to follow up with.',
  },
]

const features: {
  icon: 'plan' | 'tracking' | 'followup' | 'fees' | 'apps' | 'dashboard'
  span: string
  title: string
  text: string
}[] = [
  {
    icon: 'plan',
    span: 'span-7',
    title: 'Diet and workout plans',
    text: 'Trainers build daily meal and workout plans for each member, so every member knows what to eat and train today.',
  },
  {
    icon: 'tracking',
    span: 'span-5',
    title: 'Daily tracking',
    text: 'Members tick off meals and workouts in the app. Trainers see the day’s progress without asking for updates.',
  },
  {
    icon: 'followup',
    span: 'span-4',
    title: 'Follow-up score for trainers',
    text: 'Each member gets a simple score, so trainers can see who is keeping up and who has gone quiet and needs a call.',
  },
  {
    icon: 'fees',
    span: 'span-4',
    title: 'Fee tracking and renewals',
    text: 'Keep fees due, part payments and renewal dates in one list. See who to collect from before the month ends.',
  },
  {
    icon: 'apps',
    span: 'span-4',
    title: 'Member and trainer apps',
    text: 'One app for members to follow their plan, and one for trainers to plan the day and check who has completed it.',
  },
  {
    icon: 'dashboard',
    span: 'span-12',
    title: 'Owner dashboard',
    text: 'See who is on track, who is away and which fees are due across your gym, from your phone or laptop.',
  },
]

const trustItems = [
  { title: 'Daily plans', text: 'Meals and workouts set by your trainer' },
  { title: 'Live tracking', text: 'Members tick off as they go' },
  { title: 'Fee reminders', text: 'Know who is due this month' },
  { title: 'One dashboard', text: 'Owner view on phone or laptop' },
]

const roles: {
  name: string
  tag: string
  text: string
  points: string[]
  icon: 'plan' | 'tracking' | 'followup' | 'fees' | 'apps' | 'dashboard'
}[] = [
  {
    name: 'Owner',
    tag: 'Your gym at a glance',
    text: 'Know how the gym is doing without calling anyone.',
    points: ['On-track and away members', 'Fees due and renewals', 'Staff and branches in one place'],
    icon: 'dashboard',
  },
  {
    name: 'Trainer',
    tag: 'Plan the day in minutes',
    text: 'Set the day for every member and see who finished it.',
    points: ['Daily meals and workouts', 'Follow-up score per member', 'Today’s completion at a glance'],
    icon: 'plan',
  },
  {
    name: 'Member',
    tag: 'Know what to do today',
    text: 'Open the app, see today’s plan, and tick it off.',
    points: ['Today’s meals and workout', 'One tap to mark it done', 'Simple progress over the week'],
    icon: 'tracking',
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
    <div class="hero-bg" aria-hidden="true">
      <span class="hero-grid"></span>
      <span class="orb orb-gold"></span>
      <span class="orb orb-blue"></span>
    </div>

    <div class="container hero-inner">
      <div class="hero-copy">
        <p class="eyebrow"><span class="pulse-dot" aria-hidden="true"></span> Gym management for Indian gyms</p>
        <h1 id="hero-heading">
          Run your gym on
          <span class="grad-text">one simple app.</span>
        </h1>
        <p class="hero-lead">
          Fitcheq helps your trainers plan each member’s daily meals and workout, lets members tick them off, and
          shows you who is on track, who is away and whose fees are due.
        </p>
        <div class="hero-actions">
          <RouterLink class="btn primary lg" to="/signup">
            Start free trial
            <svg class="icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">
              <path d="M4 10h12m-5-5 5 5-5 5" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </RouterLink>
          <RouterLink class="btn lg" :to="{ path: '/', hash: '#pricing' }">See pricing</RouterLink>
        </div>
        <ul class="hero-points">
          <li>
            <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
              <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
            Owner, trainer and member apps
          </li>
          <li>
            <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
              <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
            Prices in ₹, GST extra
          </li>
        </ul>
      </div>

      <div class="hero-visual">
        <div
          class="stage"
          role="img"
          aria-label="A member’s daily plan on a phone, with cards showing a shared plan, the owner view of who is on track and whose fees are due, and a follow-up score."
        >
          <div class="stage-glow" aria-hidden="true"></div>

          <div class="phone" aria-hidden="true">
            <div class="phone-frame">
              <span class="phone-notch"></span>
              <div class="phone-status">
                <span>9:41</span>
                <span class="phone-signal"><i></i><i></i><i></i></span>
              </div>

              <div class="phone-body">
                <div class="phone-head">
                  <div>
                    <p class="phone-kicker">Monday, 14 Oct</p>
                    <p class="phone-title">Today’s plan</p>
                  </div>
                  <span class="phone-avatar">R</span>
                </div>

                <div class="phone-summary">
                  <div class="mini-ring"><span>2/3</span></div>
                  <div>
                    <p class="phone-summary-title">Almost there</p>
                    <p class="phone-summary-text">Workout left for today</p>
                  </div>
                </div>

                <div class="phone-row done">
                  <span class="phone-tick">
                    <svg viewBox="0 0 16 16" fill="none">
                      <path d="m3.5 8.5 3 3 6-6.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                    </svg>
                  </span>
                  <span class="phone-row-text"><b>Breakfast</b><small>Poha and eggs</small></span>
                  <span class="phone-row-tag">Done</span>
                </div>

                <div class="phone-row done">
                  <span class="phone-tick">
                    <svg viewBox="0 0 16 16" fill="none">
                      <path d="m3.5 8.5 3 3 6-6.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                    </svg>
                  </span>
                  <span class="phone-row-text"><b>Lunch</b><small>Dal, rice and salad</small></span>
                  <span class="phone-row-tag">Done</span>
                </div>

                <div class="phone-row">
                  <span class="phone-tick pending"></span>
                  <span class="phone-row-text"><b>Workout</b><small>Chest and triceps</small></span>
                  <span class="phone-row-tag muted">To do</span>
                </div>

                <div class="phone-bar"><span></span></div>
                <p class="phone-bar-text">2 of 3 done today</p>

                <div class="phone-week">
                  <span class="phone-week-label">This week</span>
                  <span class="phone-week-days">
                    <i class="on">M</i><i class="on">T</i><i class="on">W</i><i class="on">T</i><i class="on">F</i><i class="on">S</i><i>S</i>
                  </span>
                </div>

                <div class="phone-tabs">
                  <span class="active">
                    <svg viewBox="0 0 16 16" fill="none">
                      <path d="M3 8.5 6.2 11.5 13 4.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                    </svg>
                    Today
                  </span>
                  <span>
                    <svg viewBox="0 0 16 16" fill="none">
                      <rect x="3" y="2.5" width="10" height="11" rx="2" stroke="currentColor" stroke-width="1.6" />
                      <path d="M5.5 6h5M5.5 8.5h5M5.5 11h3" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" />
                    </svg>
                    Plan
                  </span>
                  <span>
                    <svg viewBox="0 0 16 16" fill="none">
                      <path d="M3 12.5V9m5 3.5V5m5 7.5V7" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" />
                    </svg>
                    Progress
                  </span>
                </div>
              </div>
            </div>
          </div>

          <div class="float float-plan" aria-hidden="true">
            <span class="float-icon">
              <svg viewBox="0 0 20 20" fill="none">
                <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
            </span>
            <span class="float-text"><b>Plan shared</b><small>Rahul · today</small></span>
            <span class="live-dot"></span>
          </div>

          <div class="float float-owner" aria-hidden="true">
            <p class="float-title">Owner view</p>
            <ul>
              <li><span class="dot success"></span> 12 on track</li>
              <li><span class="dot warning"></span> 3 need a nudge</li>
              <li><span class="dot danger"></span> 2 fees due</li>
            </ul>
          </div>

          <div class="float float-score" aria-hidden="true">
            <span class="score-ring">92</span>
            <span class="float-text"><b>Follow-up score</b><small>Great week</small></span>
          </div>
        </div>
      </div>
    </div>

    <div class="container">
      <ul class="trust-strip" v-reveal>
        <li v-for="item in trustItems" :key="item.title">
          <span class="trust-icon" aria-hidden="true">
            <svg viewBox="0 0 20 20" fill="none">
              <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </span>
          <span>
            <b>{{ item.title }}</b>
            <small>{{ item.text }}</small>
          </span>
        </li>
      </ul>
    </div>
  </section>

  <section id="how-it-works" class="section sunken" aria-labelledby="how-heading">
    <div class="container">
      <div class="section-head centered" v-reveal>
        <p class="section-kicker">How it works</p>
        <h2 id="how-heading">Three steps, every day</h2>
        <p>From the trainer’s plan to the member’s phone to your owner view, the whole day sits in one place.</p>
      </div>

      <ol class="steps">
        <li v-for="(step, index) in steps" :key="step.title" class="step" v-reveal="index * 90">
          <div class="step-top">
            <span class="step-number" aria-hidden="true">{{ index + 1 }}</span>
            <span class="step-role">{{ step.role }}</span>
          </div>
          <h3>{{ step.title }}</h3>
          <p>{{ step.text }}</p>
        </li>
      </ol>
    </div>
  </section>

  <section id="features" class="section" aria-labelledby="features-heading">
    <div class="container">
      <div class="section-head centered" v-reveal>
        <p class="section-kicker">Features</p>
        <h2 id="features-heading">Everything your gym needs to run the day</h2>
        <p>No extra tools to connect. Plans, tracking, fees and follow-ups live in the same place.</p>
      </div>

      <div class="features-grid">
        <article
          v-for="(feature, index) in features"
          :key="feature.title"
          class="feature"
          :class="feature.span"
          v-reveal="index * 60"
        >
          <div class="feature-copy">
            <span class="feature-icon" aria-hidden="true">
              <FeatureIcon :name="feature.icon" />
            </span>
            <h3>{{ feature.title }}</h3>
            <p>{{ feature.text }}</p>
          </div>

          <div v-if="feature.icon === 'plan'" class="feature-art plan-art" aria-hidden="true">
            <div class="art-row done">
              <span class="art-tick">
                <svg viewBox="0 0 16 16" fill="none">
                  <path d="m3.5 8.5 3 3 6-6.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
              </span>
              <span><b>Breakfast</b><small>Poha and eggs</small></span>
            </div>
            <div class="art-row done">
              <span class="art-tick">
                <svg viewBox="0 0 16 16" fill="none">
                  <path d="m3.5 8.5 3 3 6-6.5" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
                </svg>
              </span>
              <span><b>Lunch</b><small>Dal, rice and salad</small></span>
            </div>
            <div class="art-row">
              <span class="art-tick pending"></span>
              <span><b>Workout</b><small>Chest and triceps</small></span>
            </div>
          </div>

          <div v-else-if="feature.icon === 'tracking'" class="feature-art tracking-art" aria-hidden="true">
            <div class="track-ring"><span>66%</span></div>
            <div class="track-stats">
              <span><b>5 days</b><small>on track this week</small></span>
              <span><b>2 of 3</b><small>done today</small></span>
            </div>
          </div>

          <div v-else-if="feature.icon === 'dashboard'" class="feature-art chart-art" aria-hidden="true">
            <div class="chart-bars">
              <i style="--h: 48%"></i>
              <i style="--h: 72%"></i>
              <i style="--h: 58%"></i>
              <i style="--h: 86%"></i>
              <i style="--h: 64%"></i>
              <i style="--h: 94%"></i>
            </div>
            <div class="chart-legend">
              <span><span class="dot success"></span> On track</span>
              <span><span class="dot warning"></span> Needs follow-up</span>
              <span><span class="dot danger"></span> Fees due</span>
            </div>
          </div>
        </article>
      </div>
    </div>
  </section>

  <section id="roles" class="section roles-section" aria-labelledby="roles-heading">
    <div class="container">
      <div class="section-head centered" v-reveal>
        <p class="section-kicker">Built for every role</p>
        <h2 id="roles-heading">One gym, three simple views</h2>
        <p>Everyone sees only what they need, so the gym runs the same way whether you are on the floor or away.</p>
      </div>

      <div class="roles-grid">
        <article v-for="(role, index) in roles" :key="role.name" class="role-card" v-reveal="index * 80">
          <div class="role-head">
            <span class="role-icon" aria-hidden="true"><FeatureIcon :name="role.icon" /></span>
            <span class="role-name">{{ role.name }}</span>
          </div>
          <p class="role-tag">{{ role.tag }}</p>
          <p class="role-text">{{ role.text }}</p>
          <ul class="role-list">
            <li v-for="point in role.points" :key="point">
              <svg viewBox="0 0 20 20" fill="none" aria-hidden="true">
                <path d="m4 10 4 4 8-8" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
              {{ point }}
            </li>
          </ul>
        </article>
      </div>
    </div>
  </section>

  <PricingSection />

  <section id="faq" class="section" aria-labelledby="faq-heading">
    <div class="container faq-wrap">
      <div class="section-head" v-reveal>
        <p class="section-kicker">FAQ</p>
        <h2 id="faq-heading">Common questions</h2>
        <p>Short answers for gym owners and trainers getting started with Fitcheq.</p>
      </div>

      <div class="faq" v-reveal="80">
        <details v-for="item in faqs" :key="item.q">
          <summary>{{ item.q }}</summary>
          <p class="answer">{{ item.a }}</p>
        </details>
      </div>
    </div>
  </section>

  <section class="section cta-section" aria-labelledby="cta-heading">
    <div class="container">
      <div class="cta-band" v-reveal>
        <div class="cta-glow" aria-hidden="true"></div>
        <div class="cta-copy">
          <p class="cta-kicker">Start today</p>
          <h2 id="cta-heading">Ready to run your gym on one app?</h2>
          <p>Send us your gym details and our team will set you up with an invite link. Prices are in ₹, GST extra.</p>
        </div>
        <div class="cta-actions">
          <RouterLink class="btn primary lg" to="/signup">
            Start free trial
            <svg class="icon" viewBox="0 0 20 20" fill="none" aria-hidden="true">
              <path d="M4 10h12m-5-5 5 5-5 5" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </RouterLink>
          <p class="cta-note">Takes about two minutes.</p>
        </div>
      </div>
    </div>
  </section>
</template>
