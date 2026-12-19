<script setup lang="ts">
import Icon from './Icon.vue'
import type { IconName } from './paths'
import { bordered, button } from './tokens'
import type { Facility, FacilityCategory, FacilityStatus } from './facility-model'

/** The prototype's FacilityCard. */
defineProps<{ item: Facility; editable: boolean }>()
defineEmits<{ edit: [event: MouseEvent] }>()
const categoryIcon: Record<FacilityCategory, IconName> = { Amenities: 'building', Cardio: 'line', Functional: 'grid', Machines: 'bars', Strength: 'logo' }
const statusIcon: Record<FacilityStatus, IconName> = { 'In service': 'check', New: 'star', 'Under repair': 'alert' }
</script>

<template>
  <li :class="`${bordered} flex min-w-0 flex-col border-edge bg-linear-to-b from-[#242426] to-panel p-4 shadow-business-card`">
    <div class="flex flex-wrap items-center justify-between gap-2">
      <span class="grid size-10 place-items-center rounded-xl border border-edge bg-canvas text-gold"><Icon :name="categoryIcon[item.category]" :size="19" /></span>
      <span :class="`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-xs font-semibold ${item.status === 'In service' ? 'border-edge bg-canvas text-ink' : 'border-gold/30 bg-gold/10 text-gold'}`"><Icon :name="statusIcon[item.status]" :size="14" />{{ item.status }}</span>
    </div>
    <p class="mt-3 text-sm font-medium text-muted">{{ item.category }}</p>
    <h3 class="mt-1 text-base font-bold wrap-break-word">{{ item.name }}</h3>
    <p class="mt-2 mb-4 text-sm wrap-break-word text-muted">{{ item.note || 'No note added' }}</p>
    <div class="mt-auto flex items-center justify-between gap-2 border-t border-edge pt-3">
      <span class="text-sm text-muted">Qty <strong class="ml-1 text-base text-ink tabular-nums">{{ item.quantity }}</strong></span>
      <button v-if="editable" type="button" :aria-label="`Edit ${item.name}`" :class="button" @click="$emit('edit', $event)">Edit<Icon name="right" :size="14" /></button>
    </div>
  </li>
</template>
