<script setup lang="ts">
/** Original line artwork (dumbbell, kettlebell, plates and a pulse line). Decorative only. */
defineProps<{ variant?: 'hero' | 'full' }>()
</script>

<template>
  <svg class="gym-art" :viewBox="variant === 'hero' ? '0 0 300 150' : '0 0 560 420'" fill="none" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">
    <defs>
      <linearGradient id="fq-gold" gradientUnits="userSpaceOnUse" x1="0" y1="0" :x2="variant === 'hero' ? 300 : 560" :y2="variant === 'hero' ? 150 : 420"><stop offset="0" stop-color="#f3d776" /><stop offset="1" stop-color="#c8962c" /></linearGradient>
      <radialGradient id="fq-glow" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#e9c447" stop-opacity="0.28" /><stop offset="1" stop-color="#e9c447" stop-opacity="0" /></radialGradient>
    </defs>
    <template v-if="variant === 'hero'">
      <circle cx="210" cy="75" r="74" fill="url(#fq-glow)" />
      <g stroke="url(#fq-gold)" stroke-width="3" class="art-float">
        <rect x="128" y="52" width="14" height="46" rx="5" /><rect x="146" y="40" width="16" height="70" rx="6" />
        <path d="M162 75h96" /><rect x="258" y="40" width="16" height="70" rx="6" /><rect x="278" y="52" width="14" height="46" rx="5" />
      </g>
      <path class="art-pulse" d="M10 118h60l10-22 14 44 12-30 8 8h40" stroke="#e9c447" stroke-opacity="0.7" stroke-width="2.5" />
    </template>
    <template v-else>
      <circle cx="330" cy="190" r="190" fill="url(#fq-glow)" />
      <circle cx="330" cy="190" r="150" stroke="#e9c447" stroke-opacity="0.16" stroke-width="1.5" />
      <circle cx="330" cy="190" r="105" stroke="#e9c447" stroke-opacity="0.26" stroke-width="1.5" stroke-dasharray="4 10" />
      <!-- barbell -->
      <g stroke="url(#fq-gold)" stroke-width="5" class="art-float">
        <rect x="150" y="150" width="22" height="80" rx="8" /><rect x="180" y="126" width="26" height="128" rx="10" fill="#e9c447" fill-opacity="0.08" />
        <path d="M206 190h248" /><rect x="454" y="126" width="26" height="128" rx="10" fill="#e9c447" fill-opacity="0.08" /><rect x="488" y="150" width="22" height="80" rx="8" />
      </g>
      <!-- kettlebell -->
      <g stroke="#e9c447" stroke-opacity="0.85" stroke-width="4">
        <path d="M92 318c-10-34 6-56 30-56s40 22 30 56" /><circle cx="122" cy="352" r="44" fill="#e9c447" fill-opacity="0.07" />
      </g>
      <!-- pulse -->
      <path class="art-pulse" d="M210 352h70l14-34 20 68 18-48 12 14h110" stroke="#e9c447" stroke-width="4" />
      <!-- plate -->
      <g stroke="#e9c447" stroke-opacity="0.5" stroke-width="3"><circle cx="470" cy="62" r="34" /><circle cx="470" cy="62" r="10" /></g>
    </template>
  </svg>
</template>
