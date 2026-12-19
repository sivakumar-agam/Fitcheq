/**
 * Maps between the API's staff rows and the prototype's trainer profile. The extra coaching fields
 * (experience, certification, floor hours) are read under their likely names and sent only when
 * SEND_EXTRA_FIELDS is on (see docs/figma-port/api-contract.md).
 */
export const SEND_EXTRA_FIELDS = true

export type StaffRow = Record<string, any>
export const ROLE_LABEL: Record<string, string> = { owner: 'Owner', admin: 'Administrator', trainer: 'Trainer', receptionist: 'Receptionist', accountant: 'Accountant' }
export const OTHER_ROLES = [['admin', 'Administrator'], ['receptionist', 'Receptionist'], ['accountant', 'Accountant']] as const

export const specialtyOf = (r: StaffRow): string => r.speciality ?? ''
export const experienceOf = (r: StaffRow): string => { const v = r.experienceYears ?? r.experience; return v === null || v === undefined ? '' : String(v) }
export const certificationOf = (r: StaffRow): string => r.certification ?? ''
export const hoursOf = (r: StaffRow): string => r.floorHours ?? r.hours ?? ''

export const phoneLabel = (phone: string) => {
  const m = /^(?:\+?91)?(\d{10})$/.exec(phone.replace(/\s/g, ''))
  return m ? `+91 ${m[1].slice(0, 5)} ${m[1].slice(5)}` : phone
}

/** The coaching profile fields from a submitted form, in the API's shape. */
export function profilePayload(data: FormData, creating = false) {
  const value = (key: string) => String(data.get(key) ?? '').trim()
  // The create endpoint takes only values that are filled in; the update endpoint clears a field with null.
  const empty = creating ? undefined : null
  const body: Record<string, unknown> = { speciality: value('specialty'), bio: value('bio') }
  if (SEND_EXTRA_FIELDS) {
    body.experienceYears = value('experience') === '' ? empty : Number(value('experience'))
    body.certification = value('certification') || empty
    body.floorHours = value('hours') || empty
  }
  return body
}
