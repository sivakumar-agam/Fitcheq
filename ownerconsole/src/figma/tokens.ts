/** Class strings and helpers shared by every page, copied from the Figma prototype so the look matches exactly. */
export const money = (value: number) => `₹${value.toLocaleString('en-IN')}`
/** Convert paise (what the API stores) to whole rupees for display. */
export const rupees = (paise: number) => Math.round(paise / 100)
export const bordered = 'rounded-2xl border border-edge bg-panel'
export const button = 'inline-flex min-h-11 shrink-0 items-center justify-center gap-2 rounded-[10px] border border-edge bg-[#18181b] px-3 text-sm font-semibold text-ink transition-colors hover:border-[#6c5a2c] hover:bg-[#27241b]'
export const primary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-xl border border-[#dab03a] bg-linear-to-br from-[#eac54d] to-[#bd8e15] px-4 text-sm font-bold text-[#100d05] shadow-[0_4px_20px_#d5a51f35] transition-colors hover:from-[#f4d375] hover:to-[#d5a522]'
export const field = 'mt-2 block min-h-11 w-full min-w-0 rounded-lg border border-edge bg-canvas px-3 text-sm text-ink'
export const panelCard = 'min-w-0 rounded-2xl border border-edge bg-panel shadow-business-card'
export const secondary = 'inline-flex min-h-11 items-center justify-center gap-2 rounded-lg border border-edge bg-canvas px-4 text-sm font-semibold text-ink hover:border-gold'
