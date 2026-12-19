<script setup lang="ts">
import { SITE_URL } from '../lib/site'

/** Full-screen gym photo with the centred card, as in the prototype's LoginScreen. The card content is the slot. */
const link = 'rounded px-1 py-2 text-muted hover:text-gold hover:underline'
</script>

<template>
  <main class="relative isolate grid min-h-dvh place-items-center overflow-hidden bg-[#211b14] px-4 py-8 text-ink sm:px-6 sm:py-14">
    <div aria-hidden="true" class="pointer-events-none absolute inset-0 z-0 bg-[radial-gradient(ellipse_at_top_left,#655034,#282018_55%,#171413)]">
      <img src="/fitcheq-login-backdrop.webp" alt="" fetchpriority="high" class="absolute inset-0 size-full object-cover object-left lg:object-center" />
      <div class="absolute inset-0 bg-[linear-gradient(180deg,#09090933,#09090912_45%,#09090999)]" />
    </div>
    <section aria-labelledby="login-heading" class="relative z-10 w-full max-w-[440px] overflow-hidden rounded-[26px] border border-[#736243] bg-[#151414]/95 p-6 shadow-[0_30px_90px_#000c] backdrop-blur-md sm:p-9">
      <span aria-hidden="true" class="absolute inset-x-12 top-0 h-px bg-linear-to-r from-transparent via-gold to-transparent" />
      <div class="mb-7 flex items-center justify-center gap-3 border-b border-edge pb-6">
        <span class="grid size-11 place-items-center rounded-xl bg-linear-to-br from-[#f8d966] to-[#cc9b1f] text-[#171104] shadow-[0_5px_20px_#e9c44726]">
          <svg aria-hidden="true" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><path d="M3 10v4m3-7v10m3-8v6m3-10v14m3-10v6m3-8v10m3-7v4" /></svg>
        </span>
        <div><p class="text-xl leading-tight font-extrabold tracking-tight">fitcheq<span class="text-gold">.</span></p><p class="text-sm font-medium text-muted">Gym management</p></div>
      </div>
      <slot />
      <nav aria-label="Legal" class="mt-4 flex flex-wrap items-center justify-center gap-x-2 text-sm">
        <slot name="agree" />
        <a :class="link" :href="`${SITE_URL}/terms`" target="_blank" rel="noopener">Terms</a><span aria-hidden="true" class="text-muted">·</span>
        <a :class="link" :href="`${SITE_URL}/privacy`" target="_blank" rel="noopener">Privacy</a><span aria-hidden="true" class="text-muted">·</span>
        <a :class="link" :href="`${SITE_URL}/data-policy`" target="_blank" rel="noopener">Data policy</a>
      </nav>
    </section>
  </main>
</template>
