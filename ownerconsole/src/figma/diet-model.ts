import { api } from '../lib/api'

export const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday']
export const slots = [['Breakfast', '08:00'], ['Mid-morning', '11:00'], ['Lunch', '13:30'], ['Evening snack', '17:00'], ['Dinner', '20:30']]
export const variants = ['Vegetarian', 'Non-veg'] as const
export type Variant = (typeof variants)[number]
export type Meal = { description: string; kcal: string; protein: string }
export type Week = Meal[][]
export type DietTemplate = { id: string; name: string; weeks: Record<Variant, Week> }

export const blankWeek = (): Week => days.map(() => slots.map(() => ({ description: '', kcal: '', protein: '' })))
export const blankTemplate = (id: string, name: string): DietTemplate => ({ id, name, weeks: { Vegetarian: blankWeek(), 'Non-veg': blankWeek() } })
export const filled = (meal: Meal) => Boolean(meal.description.trim() || meal.kcal !== '' || meal.protein !== '')
export const numberFormat = new Intl.NumberFormat('en-IN', { maximumFractionDigits: 2 })
export const numeric = (value: string) => !value || (/^\d+(?:\.\d{1,2})?$/.test(value) && Number(value) <= 99999)
export const copyWeeks = (weeks: Record<Variant, Week>): Record<Variant, Week> => ({ Vegetarian: weeks.Vegetarian.map((d) => d.map((m) => ({ ...m }))), 'Non-veg': weeks['Non-veg'].map((d) => d.map((m) => ({ ...m }))) })

const apiVariant: Record<Variant, 'veg' | 'non_veg'> = { Vegetarian: 'veg', 'Non-veg': 'non_veg' }
const dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']
const text = (n: unknown) => (n === undefined || n === null ? '' : String(n))

/** Turn the API's diet plans (weeks.{veg|non_veg}.{mon..sun}) into the prototype's templates. */
export function fromApi(records: any[]): DietTemplate[] {
  return records.map((r) => {
    const template = blankTemplate(r.id, r.name)
    for (const variant of variants) {
      dayKeys.forEach((key, d) => {
        for (const m of r.weeks?.[apiVariant[variant]]?.[key] ?? []) {
          const i = Number(m.slot) - 1
          if (i >= 0 && i < 5) template.weeks[variant][d][i] = { description: m.description ?? '', kcal: text(m.calories), protein: text(m.proteinG) }
        }
      })
    }
    return template
  })
}

function bodyFor(template: DietTemplate) {
  const weeks: Record<string, Record<string, unknown[]>> = {}
  for (const variant of variants) {
    weeks[apiVariant[variant]] = {}
    dayKeys.forEach((key, d) => {
      weeks[apiVariant[variant]][key] = template.weeks[variant][d]
        .map((m, i) => ({ slot: i + 1, description: m.description.trim(), calories: m.kcal === '' ? undefined : Number(m.kcal), proteinG: m.protein === '' ? undefined : Number(m.protein) }))
        .filter((m) => m.description)
    })
  }
  return { name: template.name, weeks }
}

/** Create (id starts with "draft-") or update a template. Returns the saved record's id. */
export async function save(template: DietTemplate): Promise<string> {
  const body = bodyFor(template)
  if (template.id.startsWith('draft-')) return (await api('/library/diet-plans', { body })).id
  await api(`/library/diet-plans/${template.id}`, { method: 'PATCH', body })
  return template.id
}

export const remove = (template: DietTemplate) => api(`/library/diet-templates/${template.id}`, { method: 'DELETE' })
