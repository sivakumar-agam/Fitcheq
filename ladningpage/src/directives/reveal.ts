import type { Directive } from 'vue'

/**
 * Fades and lifts an element into place the first time it scrolls into view.
 * Elements stay visible when motion is reduced, when the browser has no
 * IntersectionObserver, or when JavaScript never runs.
 */
type RevealEl = HTMLElement & { __fqReveal?: IntersectionObserver }

export const reveal: Directive<RevealEl, number | undefined> = {
  mounted(el, binding) {
    const reduceMotion =
      typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches

    if (reduceMotion || typeof IntersectionObserver === 'undefined') return

    el.classList.add('reveal')
    if (binding.value) el.style.setProperty('--reveal-delay', `${binding.value}ms`)

    const cleanup = (): void => {
      el.classList.remove('reveal', 'is-visible')
      el.style.removeProperty('--reveal-delay')
    }

    const onEnd = (event: AnimationEvent): void => {
      if (event.target === el) cleanup()
    }

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (!entry.isIntersecting) continue
          observer.disconnect()
          el.addEventListener('animationend', onEnd)
          el.classList.add('is-visible')
          // Safety net for browsers that skip the animation event.
          window.setTimeout(() => {
            el.removeEventListener('animationend', onEnd)
            if (el.classList.contains('reveal')) cleanup()
          }, 1400 + (binding.value ?? 0))
        }
      },
      { threshold: 0.12, rootMargin: '0px 0px -40px 0px' },
    )

    observer.observe(el)
    el.__fqReveal = observer
  },

  unmounted(el) {
    el.__fqReveal?.disconnect()
    delete el.__fqReveal
  },
}
