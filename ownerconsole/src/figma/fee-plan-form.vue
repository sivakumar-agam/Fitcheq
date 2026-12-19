<script setup lang="ts">
import { computed, ref } from 'vue'
import { formatFee, feeOf } from './fee-format'
import { primary } from './tokens'
import { fieldClass } from './trainer-ui'

/** The prototype's FeePlanForm. */
const props = defineProps<{ plan?: Record<string, any>; busy?: boolean; error?: string }>()
const emit = defineEmits<{ save: [data: { name: string; months: number; fee: number; offered: boolean }] }>()
const fee = ref(props.plan ? String(feeOf(props.plan)) : '')
const months = ref(String(props.plan?.months ?? 1))
const canEstimate = computed(() => fee.value !== '' && Number.isFinite(Number(fee.value)) && Number(fee.value) >= 0 && Number.isInteger(Number(months.value)) && Number(months.value) > 0)
function submit(event: Event) {
  const data = new FormData(event.currentTarget as HTMLFormElement)
  emit('save', { name: String(data.get('name') ?? '').trim(), months: Number(months.value), fee: Number(fee.value), offered: data.get('availability') === 'offered' })
}
</script>

<template>
  <form class="space-y-4" @submit.prevent="submit">
    <p class="text-sm text-muted">Members see offered plans when they are added or renewed. Retired plans stay on members who already have them.</p>
    <label class="block text-sm font-semibold">Plan name<input name="name" required maxlength="80" pattern=".*\S.*" :value="plan?.name" placeholder="e.g. Monthly membership" :class="fieldClass" /></label>
    <div class="grid gap-3 sm:grid-cols-2">
      <label class="block min-w-0 text-sm font-semibold">Duration (months)<input v-model="months" name="months" type="number" min="1" max="36" step="1" required :class="fieldClass" /></label>
      <label class="block min-w-0 text-sm font-semibold">Plan fee (₹)<input v-model="fee" name="fee" type="number" min="0" max="1000000" step=".01" required :class="fieldClass" /></label>
    </div>
    <label class="block text-sm font-semibold">Availability<select name="availability" :value="plan && !plan.active ? 'not-offered' : 'offered'" :class="fieldClass"><option value="offered">Offered</option><option value="not-offered">Not offered</option></select></label>
    <div class="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-edge bg-canvas p-3 text-sm"><span class="text-muted">Equivalent per month</span><output class="font-bold text-gold tabular-nums">{{ canEstimate ? formatFee.format(Number(fee) / Number(months)) : '—' }}</output></div>
    <p v-if="error" role="alert" class="rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold">{{ error }}</p>
    <button type="submit" :disabled="busy" :class="`${primary} disabled:opacity-60`">{{ busy ? 'Saving…' : plan ? 'Save changes' : 'Add plan' }}</button>
  </form>
</template>
