<script setup lang="ts">
import { label, tone } from '../lib/format'
defineProps<{ status: string | null | undefined }>()
const TONES: Record<string, string> = {
  success: 'border-[#2f6b45] bg-[#13281c] text-[#86e0a8]',
  danger: 'border-[#8a3a3a] bg-[#3a1c1c] text-[#ff9b9b]',
  warning: 'border-[#665323] bg-[#332a17] text-gold',
  info: 'border-[#34507a] bg-[#16233a] text-[#9cc2ff]',
  '': 'border-edge bg-white/5 text-muted',
}
</script>

<template>
  <span :class="`inline-flex items-center whitespace-nowrap rounded-full border px-2.5 py-0.5 text-xs font-semibold ${TONES[tone(status)]}`">{{ label(status) }}</span>
</template>
