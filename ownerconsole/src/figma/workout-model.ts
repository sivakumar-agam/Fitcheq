import { api } from '../lib/api'

export type Exercise = [name: string, prescription: string]
export type Workout = { id: string; name: string; goal: string; minutes: number; exercises: Exercise[] }
export type Week = { id: string; name: string; days: string[] }
export type TrainingLibrary = { workouts: Workout[]; weeks: Week[] }
export const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
export const goals = ['Strength', 'Muscle gain', 'Fat loss', 'Recovery']
export const groupGoal = (goal: string) => goal.replace(/ \(edited\)$/, '')

export function fromApi(library: any, weekRecords: any[]): TrainingLibrary {
  const workouts: Workout[] = (library.workouts ?? []).map((r: any) => ({
    id: r.id, name: r.name, goal: r.goal ?? goals[0], minutes: r.minutes ?? 45,
    exercises: (r.exercises ?? []).map((e: any): Exercise => [e.name, e.prescription ?? '']),
  }))
  const weeks: Week[] = weekRecords.map((r) => ({ id: r.id, name: r.name, days: weekdays.map((_, i) => String(r.days?.[i] ?? '')) }))
  return { workouts, weeks }
}

export async function saveWorkout(w: Workout, exists: boolean): Promise<void> {
  const body = { name: w.name, goal: w.goal, minutes: w.minutes, exercises: w.exercises.map(([name, prescription]) => ({ name, prescription })) }
  if (exists) await api(`/library/workouts/${w.id}`, { method: 'PATCH', body })
  else await api('/library/workouts', { body })
}
export const removeWorkout = (id: string) => api(`/library/workouts/${id}`, { method: 'DELETE' })

/** Week templates: the day lists hold workout ids ('' = rest). */
export async function saveWeek(w: Week, exists: boolean): Promise<void> {
  const body = { name: w.name, days: w.days.map((d) => d || null) }
  if (exists) await api(`/library/workout-weeks/${w.id}`, { method: 'PATCH', body })
  else await api('/library/workout-weeks', { body })
}
export const removeWeek = (id: string) => api(`/library/workout-weeks/${id}`, { method: 'DELETE' })
