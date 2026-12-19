/** Class strings and helpers shared by the trainer, fee plan, gym and facility pages (copied from the prototype's App.tsx). */
export const coachingControl = 'min-h-11 rounded-lg border px-3 text-sm font-semibold transition-colors'
export const coachingSelected = 'border-[#665323] bg-[#332a17] text-gold'
export const coachingIdle = 'border-transparent text-muted hover:bg-panel hover:text-ink'
export const avatar = (name: string) => name.trim().split(/\s+/).slice(0, 2).map((word) => word[0]).join('').toUpperCase()
export const skeleton = 'animate-pulse rounded-2xl bg-white/5'
export const errorNotice = 'rounded-xl border border-gold/45 bg-gold/10 p-4 text-sm text-gold'
export const onboardingInput = 'mt-1.5 block min-h-11 w-full min-w-0 rounded-lg border border-[#49494f] bg-[#111113] px-3 text-sm text-ink placeholder:text-muted hover:border-[#74747e]'
export const onboardingSecondary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-lg border border-[#49494f] bg-[#202023] px-3.5 text-sm font-semibold text-ink hover:bg-[#2b2b30]'
export const fieldClass = 'mt-1.5 block min-h-11 w-full rounded-lg border border-edge bg-canvas px-3 text-ink placeholder:text-muted'
/** Header of every prototype page: a gold-tinted banner with line art. */
export const pageBanner = 'relative isolate flex flex-wrap items-end justify-between gap-5 overflow-hidden rounded-2xl border border-edge bg-linear-to-r from-[#2a2417] via-[#1b1b1c] to-[#161617] p-5 shadow-business-header sm:p-7'
export const formOf = (event: Event) => new FormData(event.currentTarget as HTMLFormElement)
