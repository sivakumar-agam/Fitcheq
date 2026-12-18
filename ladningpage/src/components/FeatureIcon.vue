<script setup lang="ts">
defineProps<{
  name: 'plan' | 'tracking' | 'followup' | 'fees' | 'apps' | 'dashboard'
}>()
</script>

<template>
  <svg viewBox="0 0 24 24" fill="none" aria-hidden="true">
    <g stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">
      <g v-if="name === 'plan'">
        <rect x="5" y="4" width="14" height="17" rx="2" />
        <path d="M9 4.5V3h6v1.5M9 9.5h6M9 13.5h6M9 17.5h4" />
      </g>

      <g v-else-if="name === 'tracking'">
        <circle cx="12" cy="12" r="9" />
        <path d="m8.5 12 2.5 2.5 4.5-5" />
      </g>

      <g v-else-if="name === 'followup'">
        <path d="M4 17.5 9.5 12l3.5 3.5L20 8" />
        <path d="M15 8h5v5" />
      </g>

      <g v-else-if="name === 'fees'">
        <path d="M6 4h12M6 8h12M9 4c4.5 0 6.5 1.6 6.5 4s-2 4-6.5 4H7l8 8" />
      </g>

      <g v-else-if="name === 'apps'">
        <rect x="7" y="2.5" width="10" height="19" rx="2.5" />
        <path d="M11 18.5h2" />
        <path d="m9.5 9 1.5 1.5L13.5 7" />
      </g>

      <g v-else>
        <path d="M3 20h18" />
        <path d="M6 20v-6M11 20V7M16 20v-9" />
      </g>
    </g>
  </svg>
</template>
