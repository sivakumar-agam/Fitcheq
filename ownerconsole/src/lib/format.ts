const inr = new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 2, minimumFractionDigits: 0 })
export const money = (paise: number | null | undefined) => (paise == null ? '–' : inr.format(paise / 100))

/** '2026-12-18' or an ISO timestamp -> '18 Dec 2026'. */
export function date(value: string | null | undefined) {
  if (!value) return '–'
  return new Date(value.length === 10 ? `${value}T00:00:00` : value).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })
}
export function shortDay(value: string) {
  return new Date(`${value}T00:00:00`).toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short' })
}
export const label = (value: string | null | undefined) => {
  if (!value) return '–'
  const text = value.replace(/_/g, ' ')
  return text.charAt(0).toUpperCase() + text.slice(1)
}

/** India-time calendar date, as the server counts days. */
export const isoToday = (offset = 0) => new Date(Date.now() + 5.5 * 3600e3 + offset * 86400e3).toISOString().slice(0, 10)
export const addDays = (day: string, n: number) => new Date(Date.parse(`${day}T00:00:00Z`) + n * 86400e3).toISOString().slice(0, 10)

type Tone = 'success' | 'danger' | 'warning' | 'info' | ''
const TONES: Record<string, Tone> = {
  on_track: 'success', paid: 'success', active: 'success', had: 'success', done: 'success',
  needs_attention: 'warning', due_soon: 'warning', frozen: 'warning',
  at_risk: 'danger', overdue: 'danger', away: 'danger',
  getting_started: 'info',
}
export const tone = (status: string | null | undefined): Tone => TONES[status ?? ''] ?? ''
export const STATUS_LABEL: Record<string, string> = {
  on_track: 'On track', needs_attention: 'Needs attention', at_risk: 'At risk', away: 'Away', getting_started: 'Getting started',
  paid: 'Paid', due_soon: 'Due soon', overdue: 'Overdue',
}
export const statusText = (s: string) => STATUS_LABEL[s] ?? label(s)

export const MEAL_SLOTS = ['Breakfast', 'Mid-morning', 'Lunch', 'Evening snack', 'Dinner']

/** WhatsApp click-to-chat link with an editable message (Indian numbers, +91 stored). */
export const whatsapp = (phone: string, message: string) => `https://wa.me/${phone.replace(/\D/g, '')}?text=${encodeURIComponent(message)}`
