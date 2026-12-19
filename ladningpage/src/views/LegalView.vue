<script setup lang="ts">
import { computed, onBeforeUnmount, ref, watch } from 'vue'
import { RouterLink } from 'vue-router'
import { fetchLegal, legalPages, type LegalDocument } from '../lib/api'

/** One view for every legal document: /terms, /privacy and /data-policy pass their slug as a prop. */
const props = defineProps<{ slug: string }>()

const doc = ref<LegalDocument | null>(null)
const state = ref<'loading' | 'ready' | 'error'>('loading')
const page = computed(() => legalPages.find((item) => item.slug === props.slug))
const title = computed(() => doc.value?.title ?? page.value?.title ?? 'Legal')
let controller: AbortController | null = null

function formatDate(value: string): string {
  const date = new Date(value.length === 10 ? `${value}T00:00:00` : value)
  return Number.isNaN(date.getTime()) ? value : date.toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' })
}

async function load(): Promise<void> {
  controller?.abort()
  controller = new AbortController()
  const { signal } = controller
  state.value = 'loading'
  doc.value = null
  try {
    const result = await fetchLegal(props.slug, signal)
    if (signal.aborted) return
    doc.value = result
    state.value = 'ready'
    document.title = `${result.title} · Fitcheq`
  } catch {
    if (!signal.aborted) state.value = 'error'
  }
}

watch(() => props.slug, load, { immediate: true })
onBeforeUnmount(() => {
  controller?.abort()
  document.title = 'Fitcheq'
})
</script>

<template>
  <section class="legal-page" aria-labelledby="legal-heading">
    <div class="container legal-layout">
      <nav class="legal-nav" aria-label="Legal documents">
        <RouterLink v-for="item in legalPages" :key="item.slug" :to="item.path" :aria-current="item.slug === slug ? 'page' : undefined">
          {{ item.title }}
        </RouterLink>
      </nav>

      <article class="legal-doc">
        <p class="legal-eyebrow">Legal</p>
        <h1 id="legal-heading">{{ title }}</h1>

        <div v-if="state === 'loading'" class="legal-skeleton" role="status" aria-busy="true" aria-label="Loading">
          <span v-for="n in 8" :key="n" :style="{ width: 60 + ((n * 13) % 40) + '%' }"></span>
        </div>

        <div v-else-if="state === 'error'" class="legal-error" role="alert">
          <p>We could not load this document just now. Please check your connection and try again.</p>
          <button class="btn" type="button" @click="load">Try again</button>
        </div>

        <template v-else-if="doc">
          <p class="legal-meta">Version {{ doc.version }} · Last updated {{ formatDate(doc.updatedOn) }}</p>
          <p v-if="doc.note" class="legal-note">{{ doc.note }}</p>
          <section v-for="section in doc.sections" :key="section.heading" class="legal-section">
            <h2>{{ section.heading }}</h2>
            <p v-for="(paragraph, index) in section.body.split(/\n{2,}/)" :key="index">{{ paragraph }}</p>
          </section>
          <p class="legal-foot">
            Questions about this document? <RouterLink :to="{ path: '/', hash: '#faq' }">Read the FAQ</RouterLink> or
            <RouterLink to="/signup">start your free trial</RouterLink>.
          </p>
        </template>
      </article>
    </div>
  </section>
</template>
