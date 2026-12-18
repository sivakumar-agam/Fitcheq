const inr = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 2, minimumFractionDigits: 0 })

export const money = (paise: number | null | undefined) => (paise == null ? '–' : inr.format(paise / 100))

/** '2026-12-18' or an ISO timestamp → '18 Dec 2026'. */
export function date(value: string | null | undefined) {
  if (!value) return '–'
  const d = new Date(value.length === 10 ? `${value}T00:00:00` : value)
  return d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
}

export function dateTime(value: string | null | undefined) {
  if (!value) return '–'
  return new Date(value).toLocaleString('en-IN', { day: 'numeric', month: 'short', hour: 'numeric', minute: '2-digit' })
}

export const label = (value: string | null | undefined) => {
  if (!value) return '–'
  const text = value.replace(/_/g, ' ')
  return text.charAt(0).toUpperCase() + text.slice(1)
}

type Tone = 'success' | 'danger' | 'warning' | 'info' | ''
const TONES: Record<string, Tone> = {
  active: 'success', paid: 'success', live: 'success', full: 'success',
  trialing: 'info', pending_approval: 'info', open: 'info', draft: 'info',
  past_due: 'warning', grace: 'warning', trial_expired: 'warning', cancel_scheduled: 'warning', read_only: 'warning',
  suspended: 'danger', rejected: 'danger', blocked: 'danger', overdue: 'danger',
}
export const tone = (status: string | null | undefined): Tone => TONES[status ?? ''] ?? ''

export const CYCLES = [
  { value: 'monthly', label: 'Monthly', months: 1 },
  { value: 'quarterly', label: 'Quarterly', months: 3 },
  { value: 'half_yearly', label: 'Half-yearly', months: 6 },
  { value: 'annual', label: 'Annual', months: 12 },
] as const

export function cyclePrice(plan: { monthlyPricePaise: number; cycleDiscounts: Record<string, number | undefined> }, cycle: string) {
  const months = CYCLES.find((c) => c.value === cycle)?.months ?? 1
  return Math.round((plan.monthlyPricePaise * months * (100 - (plan.cycleDiscounts[cycle] ?? 0))) / 100)
}
