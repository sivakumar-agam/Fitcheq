<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { onboardingSecondary } from './trainer-ui'

/** The prototype's OnboardingDialog (trainer and facility kinds), as a modal <dialog>. Mount with v-if. */
const props = defineProps<{ kind: 'trainer' | 'facility'; description: string; name: string; previewDetail: string; busy?: boolean; error?: string; footnote: string; asideTitle?: string; asideText?: string; submitLabel?: string }>()
const emit = defineEmits<{ submit: [data: FormData]; dismiss: [] }>()
const dialog = ref<HTMLDialogElement>()
const meta = { trainer: { label: 'Trainer', eyebrow: 'Trainer onboarding' }, facility: { label: 'Facility', eyebrow: 'Gym operations' } } as const
const isProfile = computed(() => props.kind === 'trainer')
const initials = computed(() => props.name.trim().split(/\s+/).filter(Boolean).slice(0, 2).map((w) => Array.from(w)[0]).join('').toLocaleUpperCase())
const glyph = { person: 'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m17-13v6m-3-3h6M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z', building: 'M3 21h18M5 21V8l7-5 7 5v13m-9 0v-6h4v6M9 10h.01m6 0h.01', close: 'm6 6 12 12M18 6 6 18', info: 'M12 11v5m0-8h.01M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0Z', arrow: 'M4 12h15m-6-6 6 6-6 6' }
const icon = computed(() => (props.kind === 'trainer' ? glyph.person : glyph.building))
onMounted(() => {
  dialog.value?.showModal()
  dialog.value?.querySelector<HTMLInputElement>('input[name=name]')?.focus({ preventScroll: true })
})
function submit(event: Event) { emit('submit', new FormData(event.currentTarget as HTMLFormElement)) }
</script>

<template>
  <dialog ref="dialog" aria-labelledby="onboarding-title" class="m-auto max-h-[calc(100dvh-1rem)] w-[calc(100%-1rem)] max-w-[970px] overflow-hidden rounded-2xl border border-[#414147] bg-[#161618] p-0 text-ink shadow-[0_28px_100px_#000b] backdrop:bg-[#060607]/75 backdrop:backdrop-blur-[3px] sm:max-h-[calc(100dvh-3rem)] sm:w-[calc(100%-3rem)]" @cancel.prevent="emit('dismiss')">
    <form class="flex max-h-[calc(100dvh-1rem-2px)] min-w-0 flex-col sm:max-h-[calc(100dvh-3rem-2px)]" @submit.prevent="submit">
      <header class="flex shrink-0 items-start gap-3 border-b border-edge bg-linear-to-r from-[#292419] via-[#201f20] to-[#1b1b1e] p-4 sm:items-center sm:gap-4 sm:px-6 sm:py-5">
        <span class="grid size-11 shrink-0 place-items-center rounded-xl border border-[#67542c] bg-[#3a301c] text-gold sm:size-13"><svg aria-hidden="true" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path :d="icon" /></svg></span>
        <div class="min-w-0 flex-1">
          <p class="text-sm font-semibold text-gold">{{ meta[kind].eyebrow }}</p>
          <h2 id="onboarding-title" class="text-2xl leading-tight font-extrabold tracking-tight sm:text-3xl">Add new {{ kind }}</h2>
          <p class="mt-1 text-sm text-muted">{{ description }}</p>
        </div>
        <button type="button" :aria-label="`Close add ${kind} form`" :class="`${onboardingSecondary} size-11 shrink-0 px-0 text-muted`" @click="emit('dismiss')"><svg aria-hidden="true" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path :d="glyph.close" /></svg></button>
      </header>
      <div class="min-h-0 overflow-y-auto overscroll-contain">
        <div class="grid items-start gap-4 p-4 sm:p-6 md:grid-cols-[minmax(0,1fr)_13rem] lg:grid-cols-[minmax(0,1fr)_15rem]">
          <div class="min-w-0 space-y-4"><slot /></div>
          <aside class="min-w-0 space-y-3 md:sticky md:top-0" :aria-label="`${meta[kind].label} preview`">
            <div class="rounded-xl border border-[#51442d] bg-linear-to-br from-[#2d2619] to-[#1e1c1a] p-4">
              <p class="text-sm font-semibold text-gold">{{ isProfile ? 'Profile preview' : `${meta[kind].label} preview` }}</p>
              <span aria-hidden="true" class="mt-4 grid size-12 place-items-center rounded-xl border border-[#67542c] bg-[#3a301c] text-base font-bold text-gold"><template v-if="isProfile && initials">{{ initials }}</template><svg v-else width="21" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path :d="icon" /></svg></span>
              <p class="mt-3 font-bold wrap-break-word">{{ name.trim() || `New ${kind}` }}</p>
              <p class="mt-1 text-sm wrap-break-word text-muted">{{ previewDetail }}</p>
            </div>
            <div v-if="asideTitle" class="rounded-xl border border-edge bg-[#1b1b1e] p-4"><h3 class="text-sm font-bold">{{ asideTitle }}</h3><p class="mt-1 text-sm leading-5 text-muted">{{ asideText }}</p></div>
          </aside>
        </div>
      </div>
      <p v-if="error" role="alert" class="mx-4 mb-3 rounded-xl border border-gold/45 bg-gold/10 p-3 text-sm text-gold sm:mx-6">{{ error }}</p>
      <footer class="flex shrink-0 flex-wrap items-center justify-between gap-x-4 gap-y-2 border-t border-edge bg-[#1b1b1e] px-4 py-3 sm:px-6">
        <p class="flex items-center gap-2 text-sm text-muted"><span class="text-gold"><svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path :d="glyph.info" /></svg></span>{{ footnote }}</p>
        <div class="ml-auto flex flex-wrap justify-end gap-2">
          <button type="button" :class="onboardingSecondary" @click="emit('dismiss')">Cancel</button>
          <button type="submit" :disabled="busy" class="inline-flex min-h-11 items-center justify-center gap-2 rounded-lg bg-gold px-4 text-sm font-bold text-[#151105] hover:bg-[#f3d67a] disabled:opacity-60">{{ busy ? 'Saving…' : (submitLabel ?? `Add ${kind}`) }}<svg aria-hidden="true" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"><path :d="glyph.arrow" /></svg></button>
        </div>
      </footer>
    </form>
  </dialog>
</template>
