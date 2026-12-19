/** The prototype's gym hours model (Monday-first, two sessions a day) and its conversion to the API's week. */
export const gymDays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
export const dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'] as const
export const gymTimeZone = 'Asia/Kolkata'
export type GymDay = { closed: boolean; opens: string; closes: string; eveningOpens: string; eveningCloses: string }
export type GymProfile = { name: string; address: string; phone: string; about: string; hours: GymDay[] }

export function gymTime(value: string) {
  const [hours, minutes] = value.split(':').map(Number)
  return `${hours % 12 || 12}:${String(minutes).padStart(2, '0')} ${hours < 12 ? 'AM' : 'PM'}`
}

export function fromApi(g: any): GymProfile {
  return {
    name: g.name ?? '', address: g.address ?? '', phone: g.phone ?? '', about: g.about ?? '',
    hours: dayKeys.map((k) => {
      const d = g.hours?.[k] ?? { closed: true, sessions: [] }
      const [a, b] = d.sessions ?? []
      return { closed: !!d.closed || !a, opens: a?.open ?? '06:00', closes: a?.close ?? '21:00', eveningOpens: b?.open ?? '', eveningCloses: b?.close ?? '' }
    }),
  }
}

export function toApi(p: GymProfile) {
  const hours: Record<string, unknown> = {}
  dayKeys.forEach((k, i) => {
    const d = p.hours[i]
    hours[k] = d.closed ? { closed: true, sessions: [] } : { closed: false, sessions: [{ open: d.opens, close: d.closes }, ...(d.eveningOpens && d.eveningCloses ? [{ open: d.eveningOpens, close: d.eveningCloses }] : [])] }
  })
  return { name: p.name, phone: p.phone, address: p.address, about: p.about, hours }
}

/** The first problem with the hours, in the prototype's words, or ''. */
export function hoursProblem(p: GymProfile): string {
  for (const [index, day] of p.hours.entries()) {
    if (day.closed) continue
    if (!day.opens || !day.closes || day.opens >= day.closes) return `${gymDays[index]}: Session 1 needs an opening time before its closing time.`
    if ((day.eveningOpens || day.eveningCloses) && (!day.eveningOpens || !day.eveningCloses || day.eveningOpens >= day.eveningCloses || day.eveningOpens < day.closes)) return `${gymDays[index]}: Session 2 needs both times and must not overlap Session 1.`
  }
  return ''
}
