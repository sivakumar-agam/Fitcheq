<script setup lang="ts">
import { onMounted, ref, watch } from 'vue'

/** Counts up to a number once, then stays in step with it. Shows the final value at once when motion is reduced. */
const props = defineProps<{ value: number; format?: (n: number) => string }>()
const shown = ref(0)
function run(to: number) {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches || !Number.isFinite(to)) return void (shown.value = to)
  const from = shown.value
  const start = performance.now()
  const step = (now: number) => {
    const t = Math.min(1, (now - start) / 700)
    shown.value = Math.round(from + (to - from) * (1 - Math.pow(1 - t, 3)))
    if (t < 1) requestAnimationFrame(step)
  }
  requestAnimationFrame(step)
}
onMounted(() => run(props.value))
watch(() => props.value, run)
</script>

<template><span class="tabular-nums">{{ format ? format(shown) : shown }}</span></template>
