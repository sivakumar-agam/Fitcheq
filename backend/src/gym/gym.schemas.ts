import { z } from 'zod';
import { phone, uuid } from '../platform/schemas';

const text = (max: number) => z.string().trim().min(1).max(max);
const day = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use a date like 2026-12-18').refine((v) => !Number.isNaN(Date.parse(v)), 'Not a real date');
export { day, uuid };

export const otpRequestSchema = z.object({ phone });
export const otpVerifySchema = z.object({ phone, code: z.string().regex(/^\d{6}$/, 'Enter the 6-digit code'), tenantId: uuid.optional() });

/** Owners and staff sign in with their email; a mobile number still works for older accounts. One of the two is required. */
export const gymSignInSchema = z
  .object({
    email: z.email().max(200).transform((v) => v.trim().toLowerCase()).optional(),
    phone: phone.optional(),
    password: z.string().min(1).max(200),
    tenantId: uuid.optional(),
  })
  .refine((v) => v.email || v.phone, { message: 'Enter your email address', path: ['email'] });

const personFields = {
  name: text(120),
  phone,
  email: z.email().max(200).optional(),
};

export const createMemberSchema = z.object({
  ...personFields,
  gender: z.enum(['male', 'female', 'other']).optional(),
  birthDate: day.optional(),
  heightCm: z.number().int().min(50).max(260).optional(),
  idealWeightKg: z.number().min(20).max(250).optional(),
  targetWeightKg: z.number().min(20).max(250).optional(),
  /** Starting weight: logged as the first weigh-in and kept as the member's start weight. */
  weightKg: z.number().min(20).max(400).optional(),
  /** A fee agreed outside the fee plans, in paise. */
  customFeePaise: z.number().int().min(0).max(100_000_000).optional(),
  /** The date the membership is paid through, when the member has already paid. */
  paidUntil: day.optional(),
  goal: z.string().trim().max(200).optional(),
  dietType: z.enum(['veg', 'non_veg']).default('veg'),
  trainerId: uuid.optional(),
  feePlanId: uuid.optional(),
  joinedOn: day.optional(),
  notes: z.string().trim().max(2000).optional(),
});
export type CreateMember = z.infer<typeof createMemberSchema>;

export const updateMemberSchema = z
  .object({
    name: text(120),
    email: z.email().max(200),
    gender: z.enum(['male', 'female', 'other']),
    birthDate: day,
    heightCm: z.number().int().min(50).max(260),
    idealWeightKg: z.number().min(20).max(250).nullable(),
    targetWeightKg: z.number().min(20).max(250).nullable(),
    startWeightKg: z.number().min(20).max(400).nullable(),
    customFeePaise: z.number().int().min(0).max(100_000_000).nullable(),
    goal: z.string().trim().max(200),
    dietType: z.enum(['veg', 'non_veg']),
    trainerId: uuid.nullable(),
    feePlanId: uuid.nullable(),
    status: z.enum(['active', 'frozen']),
    notes: z.string().trim().max(2000),
  })
  .partial();

export const listMembersSchema = z.object({
  q: z.string().trim().max(100).optional(),
  trainerId: uuid.optional(),
  unassigned: z.enum(['true']).optional(),
  fee: z.enum(['paid', 'due_soon', 'overdue', 'not_set']).optional(),
  status: z.enum(['active', 'frozen', 'archived']).default('active'),
});

/** The Members page: one row per member with activity, weights and membership, over a 7, 14 or 30 day window. */
export const directoryQuerySchema = z.object({
  q: z.string().trim().max(100).optional(),
  trainerId: uuid.optional(),
  unassigned: z.enum(['true']).optional(),
  membership: z.enum(['paid', 'overdue', 'due_soon', 'not_set']).optional(),
  status: z.enum(['active', 'frozen', 'archived']).default('active'),
  days: z.coerce.number().int().refine((d) => [7, 14, 30].includes(d), 'Use 7, 14 or 30').default(14),
});

export const createStaffSchema = z.object({
  ...personFields,
  role: z.enum(['admin', 'accountant', 'receptionist', 'trainer']),
  speciality: z.string().trim().max(120).optional(),
  bio: z.string().trim().max(1000).optional(),
  experienceYears: z.number().int().min(0).max(80).optional(),
  certification: z.string().trim().max(180).optional(),
  floorHours: z.string().trim().max(100).optional(),
});
export const updateStaffSchema = z
  .object({
    name: text(120), email: z.email().max(200), speciality: z.string().trim().max(120), bio: z.string().trim().max(1000), active: z.boolean(),
    experienceYears: z.number().int().min(0).max(80).nullable(), certification: z.string().trim().max(180).nullable(), floorHours: z.string().trim().max(100).nullable(),
  })
  .partial();

export const feePlanSchema = z.object({
  name: text(80),
  months: z.number().int().min(1).max(36),
  pricePaise: z.number().int().min(0).max(100_000_000),
  active: z.boolean().default(true),
});
/** Built without the defaults: a partial update must not reset fields that were not sent (e.g. reactivate a retired plan). */
export const updateFeePlanSchema = feePlanSchema.omit({ active: true }).partial().extend({ active: z.boolean().optional() });

export const paymentSchema = z.object({
  amountPaise: z.number().int().min(1).max(100_000_000),
  method: z.enum(['cash', 'upi', 'card', 'bank_transfer', 'cheque', 'other']),
  reference: z.string().trim().max(120).optional(),
  paidOn: day.optional(),
  /** Months bought; defaults to the member's fee plan. */
  months: z.number().int().min(1).max(36).optional(),
  /** Paid-through date given directly instead of months. It must not be before the payment date. */
  paidThrough: day.optional(),
  /** The plan this payment is for; it also becomes the member's plan. */
  feePlanId: uuid.optional(),
});

export const weightSchema = z.object({ onDate: day.optional(), weightKg: z.number().min(20).max(400) });

const mealItem = z.object({
  slot: z.number().int().min(1).max(5),
  description: text(300),
  calories: z.number().int().min(0).max(5000).optional(),
  proteinG: z.number().min(0).max(500).optional(),
});
/** A meal in a weekly template: the description may be empty when only the numbers are known. */
const weekMeal = z.object({
  slot: z.number().int().min(1).max(5),
  description: z.string().trim().max(300).default(''),
  calories: z.number().int().min(0).max(99999).optional(),
  proteinG: z.number().min(0).max(99999).optional(),
});
const weekDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'] as const;
const dietWeek = z.object(Object.fromEntries(weekDays.map((d) => [d, z.array(weekMeal).max(5)])) as Record<(typeof weekDays)[number], z.ZodArray<typeof weekMeal>>).superRefine((w, ctx) => {
  for (const d of weekDays) {
    const slots = w[d].map((m) => m.slot);
    if (new Set(slots).size !== slots.length) ctx.addIssue({ code: 'custom', message: 'Each meal slot can be used once a day', path: [d] });
  }
});
export const dietWeeksSchema = z.object({ veg: dietWeek, non_veg: dietWeek });
export const dietPlanSchema = z.object({ name: text(100), weeks: dietWeeksSchema });
export const updateDietPlanSchema = dietPlanSchema.partial();
/** Replaces the day's meals: slots left out are cleared. */
export const mealPlanSchema = z.object({ meals: z.array(mealItem).max(5) });
export const workoutPlanSchema = z.object({ title: text(120), details: z.string().trim().max(4000).default(''), note: z.string().trim().max(500).optional() }).nullable();
/** One call for the 'Save day' button: the day's meals and workout together. */
export const dayPlanSchema = z.object({ meals: z.array(mealItem).max(5), workout: workoutPlanSchema });

export const copyDaySchema = z.object({
  fromDate: day,
  toDates: z.array(day).min(1).max(30),
  /** Existing plans on target days are kept unless this is true. */
  overwrite: z.boolean().default(false),
});
export const applyTemplateSchema = z.object({
  templateId: uuid,
  startDate: day,
  days: z.number().int().min(1).max(14).default(1),
  overwrite: z.boolean().default(false),
  /** For weekly templates: which diet to take the meals from. Defaults to the member's own diet type. */
  variant: z.enum(['veg', 'non_veg']).optional(),
});

export const rangeSchema = z.object({ from: day.optional(), to: day.optional() });
export const mealLogSchema = z.object({ status: z.enum(['had', 'skipped']).nullable() });
export const workoutLogSchema = z.object({ status: z.enum(['done', 'skipped']).nullable() });
export const slotParam = z.coerce.number().int().min(1).max(5);

export const WORKOUT_FOCUSES = ['Strength', 'Muscle gain', 'Fat loss', 'Recovery'] as const;
const exercise = z.object({ name: text(100), prescription: text(100) });
export const libraryWorkoutSchema = z.object({
  name: text(120),
  /** Optional when `exercises` is given: it is then written from the exercise list, one per line. */
  details: z.string().trim().max(4000).default(''),
  /** Training focus. The four focuses are suggestions; a legacy value is accepted. */
  goal: z.string().trim().min(1).max(60).optional(),
  minutes: z.number().int().min(1).max(999).optional(),
  exercises: z.array(exercise).min(1).max(40).optional(),
});
export const workoutWeekSchema = z.object({ name: text(100), days: z.array(uuid.nullable()).length(7) });
export const updateWorkoutWeekSchema = workoutWeekSchema.partial();
export const dietTemplateSchema = z.object({ name: text(120), dietType: z.enum(['veg', 'non_veg']), meals: z.array(mealItem).min(1).max(5) });

export const periodSchema = z.object({ days: z.coerce.number().int().refine((d) => [7, 14, 30].includes(d), 'Use 7, 14 or 30').default(7) });
export const clientsQuerySchema = periodSchema.extend({ trainerId: uuid.optional(), unassigned: z.enum(['true']).optional() });
export const reminderSchema = z.object({ message: text(500), topic: z.enum(['workouts', 'payment', 'general']).optional() });
export const progressQuerySchema = z.object({ month: z.string().regex(/^\d{4}-(0[1-9]|1[0-2])$/, 'Use a month like 2026-12').optional() });

export const updateLibraryWorkoutSchema = libraryWorkoutSchema.omit({ details: true }).partial().extend({ details: z.string().trim().max(4000).optional() });
export const updateDietTemplateSchema = dietTemplateSchema.partial();

export const changePasswordSchema = z.object({ currentPassword: z.string().min(1).max(200), newPassword: z.string().min(8, 'Use at least 8 characters').max(200) });

/** What a member may change about themselves. The ideal weight stays the trainer's figure. */
export const ownProfileSchema = z
  .object({
    heightCm: z.number().int().min(50).max(260),
    targetWeightKg: z.number().min(20).max(250).nullable(),
    goal: z.string().trim().max(200),
    dietType: z.enum(['veg', 'non_veg']),
  })
  .partial();
export const consentSchema = z.object({ version: z.string().min(1).max(60) });
export const deletionRequestSchema = z.object({ reason: z.string().trim().max(500).optional() });
export const resolveDeletionSchema = z.object({ status: z.enum(['done', 'ignored']) });

const hhmm = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/, 'Use a time like 06:30');
const dayHours = z
  .object({ closed: z.boolean(), sessions: z.array(z.object({ open: hhmm, close: hhmm })).max(2) })
  .superRefine((d, ctx) => {
    if (d.closed) return;
    if (d.sessions.length === 0) ctx.addIssue({ code: 'custom', message: 'Add an opening time, or mark the day closed' });
    d.sessions.forEach((x, i) => {
      if (x.close <= x.open) ctx.addIssue({ code: 'custom', message: 'Closing time must be after opening time', path: ['sessions', i, 'close'] });
    });
    if (d.sessions.length === 2 && d.sessions[1].open < d.sessions[0].close) {
      ctx.addIssue({ code: 'custom', message: 'The second session must start after the first one ends', path: ['sessions', 1, 'open'] });
    }
  });
export const weekHoursSchema = z.object({ mon: dayHours, tue: dayHours, wed: dayHours, thu: dayHours, fri: dayHours, sat: dayHours, sun: dayHours });
export const gymProfileSchema = z
  .object({
    name: text(120), phone: z.string().trim().max(30), address: z.string().trim().max(300), about: z.string().trim().max(1000), hours: weekHoursSchema,
    /** Opening hours as one row per weekday, Monday first; an alternative to `hours`. Times are 'HH:MM' or ''. */
    schedule: z.array(z.object({ closed: z.boolean(), opens: z.union([hhmm, z.literal('')]), closes: z.union([hhmm, z.literal('')]), eveningOpens: z.union([hhmm, z.literal('')]), eveningCloses: z.union([hhmm, z.literal('')]) })).length(7),
  })
  .partial();

export const facilitySchema = z.object({
  name: text(100),
  /** The older two-value status. Prefer `state`; when both are sent, `state` wins. */
  status: z.enum(['working', 'under_repair']).optional(),
  state: z.enum(['in_service', 'new', 'under_repair']).optional(),
  category: z.enum(['Amenities', 'Cardio', 'Functional', 'Machines', 'Strength']).default('Amenities'),
  quantity: z.number().int().min(1).max(999_999).default(1),
  notes: z.string().trim().max(500).optional(),
});
export const updateFacilitySchema = facilitySchema.omit({ category: true, quantity: true }).partial().extend({
  category: z.enum(['Amenities', 'Cardio', 'Functional', 'Machines', 'Strength']).optional(),
  quantity: z.number().int().min(1).max(999_999).optional(),
  notes: z.string().trim().max(500).nullable().optional(),
});

/** The owner's own workspace profile (the 'My profile' page). The sign-in mobile number cannot be changed here. */
export const accountProfileSchema = z
  .object({
    displayName: z.string().trim().min(1, 'Enter a name of 1–100 characters.').max(100, 'Enter a name of 1–100 characters.'),
    jobTitle: z.string().trim().max(80, 'Use 80 characters or fewer.'),
    contactEmail: z.union([z.literal(''), z.email('Enter a valid email address.').max(254, 'Enter a valid email address.')]),
  })
  .partial();
export const postSchema = z
  .object({ kind: z.enum(['message', 'event']), title: text(120), body: z.string().trim().max(2000).default(''), eventOn: day.optional() })
  .refine((p) => p.kind !== 'event' || !!p.eventOn, { message: 'An event needs a date', path: ['eventOn'] });
export const postsQuerySchema = z.object({ kind: z.enum(['message', 'event']).optional() });

/** The trainer's figures for a client: the ideal weight is the trainer's, the target is the member's goal. */
export const coachGoalSchema = z.object({
  idealWeightKg: z.number().min(20).max(250).nullable().optional(),
  targetWeightKg: z.number().min(20).max(250).nullable().optional(),
  /** The 'Body and goal' dialog also sets the goal text and the starting weight. */
  startWeightKg: z.number().min(20).max(400).nullable().optional(),
  goal: z.string().trim().max(200).optional(),
});
