<script setup lang="ts">
import { computed } from 'vue'
import Icon from './Icon.vue'
import { formatFee, feeOf } from './fee-format'
import { button } from './tokens'
import { coachingSelected } from './trainer-ui'

/** The prototype's FeePlanCard. */
const props = defineProps<{ plan: Record<string, any>; editable: boolean }>()
defineEmits<{ edit: [] }>()
const details = computed(() => [
  { label: 'Duration', value: `${props.plan.months} ${props.plan.months === 1 ? 'month' : 'months'}`, icon: 'calendar' as const },
  { label: 'Per month', value: formatFee.format(feeOf(props.plan) / props.plan.months), icon: 'renew' as const },
  { label: 'Members', value: props.plan.members === undefined ? '—' : String(props.plan.members), icon: 'users' as const },
])
</script>

<template>
  <article class="@container min-w-0 overflow-hidden rounded-2xl border border-edge bg-[#19191b] shadow-business-card">
    <div class="grid @2xl:grid-cols-[minmax(0,1fr)_minmax(12rem,.42fr)]">
      <div class="min-w-0 p-4 sm:p-5">
        <header class="flex flex-wrap items-start justify-between gap-3">
          <div class="flex min-w-0 items-center gap-3">
            <span aria-hidden="true" class="grid size-11 shrink-0 place-items-center rounded-xl border border-[#534522] bg-[#302819] text-gold"><Icon name="receipt" :size="21" /></span>
            <div class="min-w-0 break-words"><p class="text-sm text-muted">Membership plan</p><h3 class="text-xl font-bold tracking-tight">{{ plan.name }}</h3></div>
          </div>
          <span :class="`inline-flex items-center gap-1.5 rounded-md border px-2 py-1 text-xs font-semibold ${plan.active ? coachingSelected : 'border-edge bg-panel text-muted'}`"><Icon :name="plan.active ? 'check' : 'close'" :size="14" />{{ plan.active ? 'Offered' : 'Not offered' }}</span>
        </header>
        <dl class="mt-5 grid gap-3 rounded-xl border border-edge bg-canvas p-3 min-[420px]:grid-cols-3">
          <div v-for="d in details" :key="d.label" class="min-w-0"><dt class="flex items-center gap-1.5 text-sm text-muted"><span class="text-gold"><Icon :name="d.icon" :size="15" /></span>{{ d.label }}</dt><dd class="mt-1 break-words text-base font-bold tabular-nums">{{ d.value }}</dd></div>
        </dl>
      </div>
      <div class="flex min-w-0 flex-wrap items-center justify-between gap-4 border-t border-edge bg-linear-to-br from-[#292419] to-[#1c1b18] p-4 sm:p-5 @2xl:flex-col @2xl:items-start @2xl:justify-center @2xl:border-t-0 @2xl:border-l">
        <div class="min-w-0"><p class="text-sm font-semibold text-muted">Plan fee</p><p class="mt-1 break-words text-3xl font-extrabold tracking-tight text-gold tabular-nums">{{ formatFee.format(feeOf(plan)) }}</p></div>
        <button v-if="editable" type="button" :class="button" :aria-label="`Edit ${plan.name}`" @click="$emit('edit')">Edit plan<Icon name="right" :size="16" /></button>
      </div>
    </div>
  </article>
</template>
