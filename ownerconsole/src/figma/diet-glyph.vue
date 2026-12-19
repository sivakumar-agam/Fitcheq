<script setup lang="ts">
/** The prototype's local Glyph (diet and workout pages): 18px stroke icons at stroke-width 1.7. */
const symbols = {
  diet: 'M12 7c-4-3-9-1-9 4 0 6 4 10 6 10l3-1 3 1c2 0 6-4 6-10 0-5-5-7-9-4Zm0 0c0-3 2-4 4-5',
  plus: 'M12 5v14M5 12h14', save: 'm5 12 4 4L19 6', copy: 'M8 8h12v12H8zM16 4H4v12',
  sheet: 'M5 3h14v18H5zM8 8h8m-8 4h8m-8 4h5', clock: 'M12 8v4l3 2m6-2a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z',
  close: 'm6 6 12 12M18 6 6 18', arrow: 'm9 6 6 6-6 6',
  weight: 'M3 10v4m3-7v10m3-5h6m3-5v10m3-7v4',
  list: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  calendar: 'M4 6h16v15H4zM4 10h16M8 3v5m8-5v5',
  search: 'M20 20l-4-4m2-5a7 7 0 1 1-14 0 7 7 0 0 1 14 0Z',
  edit: 'm4 16 12-12 4 4L8 20H4zM13 7l4 4', check: 'm5 12 4 4L19 6',
  trash: 'M4 7h16M10 11v6m4-6v6M6 7l1 13h10l1-13M9 7V4h6v3',
  message: 'M20 11.5a8 8 0 0 1-8 8 9 9 0 0 1-3.4-.7L4 20l1.1-4A8 8 0 1 1 20 11.5Z',
  megaphone: 'M3 11v3a1 1 0 0 0 1 1h3l7 4V6L7 10H4a1 1 0 0 0-1 1Zm14-1a3 3 0 0 1 0 5',
  inbox: 'M3 13h5l1 3h6l1-3h5M5 5h14l2 8v6H3v-6z',
  userx: 'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2m11-14a4 4 0 1 1-8 0 4 4 0 0 1 8 0Zm4 1 5 5m0-5-5 5',
}
export type GlyphName = keyof typeof symbols
withDefaults(defineProps<{ name: GlyphName; size?: number }>(), { size: 18 })
</script>

<template>
  <svg aria-hidden="true" :width="size" :height="size" viewBox="0 0 24 24" class="shrink-0" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path :d="symbols[name]" /></svg>
</template>
