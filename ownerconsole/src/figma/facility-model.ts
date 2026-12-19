/** The prototype's facility model and its mapping to the API's facility rows (see docs/figma-port/api-contract.md). */
export const facilityCategories = ['Amenities', 'Cardio', 'Functional', 'Machines', 'Strength'] as const
export const facilityStatuses = ['In service', 'New', 'Under repair'] as const
export type FacilityCategory = (typeof facilityCategories)[number]
export type FacilityStatus = (typeof facilityStatuses)[number]
export type Facility = { id: string; name: string; category: FacilityCategory; quantity: number; status: FacilityStatus; note: string }

const statusFromApi: Record<string, FacilityStatus> = { working: 'In service', in_service: 'In service', new: 'New', under_repair: 'Under repair' }
const stateToApi: Record<FacilityStatus, string> = { 'In service': 'in_service', New: 'new', 'Under repair': 'under_repair' }

export function fromApi(row: any): Facility {
  const category = facilityCategories.find((c) => c.toLowerCase() === String(row.category ?? '').toLowerCase()) ?? 'Amenities'
  return { id: row.id, name: row.name, category, quantity: Number(row.quantity ?? 1) || 1, status: statusFromApi[row.state ?? row.status] ?? 'In service', note: row.notes ?? row.note ?? '' }
}

export function toApi(f: { name: string; category: FacilityCategory; quantity: number; status: FacilityStatus; note: string }, creating = false) {
  return { name: f.name, state: stateToApi[f.status], category: f.category, quantity: f.quantity, notes: f.note || (creating ? undefined : null) }
}
