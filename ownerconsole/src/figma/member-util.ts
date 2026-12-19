import { addDays, isoToday } from '../lib/format'

/** Helpers shared by the member screens: the prototype's date and label formatting, applied to API values. */
export const avatar = (name: string) => name.trim().split(/\s+/).slice(0, 2).map((word) => word[0]).join('').toUpperCase()
export const kg = (value?: number | string | null) => (value !== undefined && value !== null && value !== '' ? `${Number(value).toFixed(1)} kg` : '—')
export const asDate = (key: string) => new Date(`${key}T12:00:00Z`)
export const dateKey = (date: Date) => date.toISOString().slice(0, 10)
export const offset = (key: string, days: number) => addDays(key, days)
export const todayKey = () => isoToday()
export const dateLabel = (key: string, options: Intl.DateTimeFormatOptions = { day: 'numeric', month: 'short', year: 'numeric' }) => asDate(key).toLocaleDateString('en-GB', { ...options, timeZone: 'UTC' })
export const weekStart = (key: string) => offset(key, -((asDate(key).getUTCDay() + 6) % 7))
export const daysBetween = (from: string, to: string) => Math.round((asDate(to).getTime() - asDate(from).getTime()) / 86400e3)

export type Membership = 'Paid' | 'Overdue' | 'Due soon' | 'Not set'
/** The membership badge text and state, in the prototype's wording ("Paid till 16 Jan", "Overdue 15d", "Due in 1d"). */
export function membership(paidUntil: string | null | undefined, today = todayKey()): { status: Membership; text: string } {
  if (!paidUntil) return { status: 'Not set', text: 'Not set' }
  const left = daysBetween(today, paidUntil)
  if (left < 0) return { status: 'Overdue', text: `Overdue ${-left}d` }
  if (left <= 7) return { status: 'Due soon', text: left === 0 ? 'Due today' : `Due in ${left}d` }
  return { status: 'Paid', text: `Paid till ${dateLabel(paidUntil, { day: 'numeric', month: 'short' })}` }
}

/** "4 days ago", "Today", "No workout yet", from the last day a workout was marked done. */
export function sinceLabel(day: string | null | undefined, empty = 'No workout yet') {
  if (!day) return empty
  const n = daysBetween(day, todayKey())
  return n <= 0 ? 'Today' : n === 1 ? 'Yesterday' : `${n} days ago`
}

export const dietLabel = (v: string | null | undefined) => (v === 'veg' ? 'Veg' : v === 'non_veg' ? 'Non-veg' : undefined)
export const percent = (n: number, d: number) => (d > 0 ? Math.round((n / d) * 100) : null)
export const methodLabel = (v: string) => ({ cash: 'Cash', upi: 'UPI', card: 'Card', bank_transfer: 'Bank transfer', cheque: 'Cheque', other: 'Other' } as Record<string, string>)[v] ?? v
