export type BillingCycle = 'monthly' | 'quarterly' | 'half_yearly' | 'annual'

export interface CycleDiscounts {
  quarterly?: number
  half_yearly?: number
  annual?: number
}

export interface Plan {
  code: string
  name: string
  description: string
  monthlyPricePaise: number
  setupFeePaise: number
  cycleDiscounts: CycleDiscounts
  trialDays: number
  maxMembers: number | null
  maxBranches: number | null
  maxStaff: number | null
  features: string[]
}

export interface PlansResponse {
  plans: Plan[]
  gstPercent: number
  signupEnabled: boolean
}

/** API base, without a trailing slash. Defaults to the local backend. */
export const API_URL = (import.meta.env.VITE_API_URL || 'http://localhost:3000/v1').replace(/\/+$/, '')

export const billingCycles: { value: BillingCycle; label: string; months: number; note: string }[] = [
  { value: 'monthly', label: 'Monthly', months: 1, note: 'monthly' },
  { value: 'quarterly', label: 'Quarterly', months: 3, note: 'every 3 months' },
  { value: 'half_yearly', label: 'Half-yearly', months: 6, note: 'every 6 months' },
  { value: 'annual', label: 'Annual', months: 12, note: 'once a year' },
]

export function cycleMonths(cycle: BillingCycle): number {
  return billingCycles.find((option) => option.value === cycle)?.months ?? 1
}

export function cycleNote(cycle: BillingCycle): string {
  return billingCycles.find((option) => option.value === cycle)?.note ?? 'billed monthly'
}

/** The discount percentage for a cycle, or 0 for monthly. */
export function cycleDiscount(plan: Plan, cycle: BillingCycle): number {
  if (cycle === 'monthly') return 0
  return plan.cycleDiscounts[cycle] ?? 0
}

/** Per-month price in paise after the cycle's discount. */
export function monthlyPriceFor(plan: Plan, cycle: BillingCycle): number {
  const discount = cycleDiscount(plan, cycle)
  return Math.round((plan.monthlyPricePaise * (100 - discount)) / 100)
}

const rupeeFormat = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 0 })

/** Format integer paise as rupees with Indian digit grouping, e.g. ₹1,999. */
export function formatRupees(paise: number): string {
  return `₹${rupeeFormat.format(Math.round(paise / 100))}`
}

export function limitLabel(value: number | null, singular: string, plural: string): string {
  if (value === null) return `Unlimited ${plural}`
  return `Up to ${value} ${value === 1 ? singular : plural}`
}

export async function fetchPlans(signal?: AbortSignal): Promise<PlansResponse> {
  const response = await fetch(`${API_URL}/public/plans`, {
    headers: { Accept: 'application/json' },
    signal,
  })
  if (!response.ok) {
    throw new Error(`Plans request failed with status ${response.status}`)
  }
  return (await response.json()) as PlansResponse
}

/** Read a server error body, where `message` may be a string or an array of strings. */
export function readErrorMessage(body: unknown, fallback: string): string[] {
  if (body && typeof body === 'object' && 'message' in body) {
    const message = (body as { message?: unknown }).message
    if (typeof message === 'string' && message.trim()) return [message]
    if (Array.isArray(message)) {
      const messages = message.filter((item): item is string => typeof item === 'string' && item.trim().length > 0)
      if (messages.length) return messages
    }
  }
  return [fallback]
}

export interface LegalSummary {
  slug: string
  title: string
  version: string
  updatedOn: string
}

export interface LegalDocument extends LegalSummary {
  note?: string | null
  sections: { heading: string; body: string }[]
}

/** The legal documents the site links to, in footer order. Titles are fallbacks for when the API cannot be reached. */
export const legalPages: { slug: string; path: string; title: string; short: string }[] = [
  { slug: 'terms', path: '/terms', title: 'Terms and Conditions', short: 'Terms' },
  { slug: 'privacy', path: '/privacy', title: 'Privacy Policy', short: 'Privacy' },
  { slug: 'data-policy', path: '/data-policy', title: 'Data Retention and Protection Policy', short: 'Data policy' },
]

export async function fetchLegal(slug: string, signal?: AbortSignal): Promise<LegalDocument> {
  const response = await fetch(`${API_URL}/public/legal/${encodeURIComponent(slug)}`, {
    headers: { Accept: 'application/json' },
    signal,
  })
  if (!response.ok) {
    throw new Error(`Legal document request failed with status ${response.status}`)
  }
  return (await response.json()) as LegalDocument
}
