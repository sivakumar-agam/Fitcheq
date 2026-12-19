import { sql } from 'drizzle-orm';
import {
  bigint,
  boolean,
  date,
  index,
  integer,
  jsonb,
  pgSchema,
  primaryKey,
  real,
  text,
  timestamp,
  uniqueIndex,
  uuid,
} from 'drizzle-orm/pg-core';

/**
 * Everything lives in its own schema, not `public`: on Supabase the `public`
 * schema is served by the auto-generated Data API, and these tables must only
 * ever be reached through this backend.
 */
export const fitcheq = pgSchema('fitcheq');

const id = () => uuid().primaryKey().default(sql`gen_random_uuid()`);
const createdAt = () => timestamp('created_at', { withTimezone: true }).notNull().defaultNow();
const updatedAt = () => timestamp('updated_at', { withTimezone: true }).notNull().defaultNow();

export const PLATFORM_ROLES = ['super_admin', 'support', 'finance'] as const;
export type PlatformRole = (typeof PLATFORM_ROLES)[number];

export const TENANT_STATUSES = ['pending_approval', 'active', 'suspended', 'rejected', 'closed'] as const;
export type TenantStatus = (typeof TENANT_STATUSES)[number];

export const SUBSCRIPTION_STATES = [
  'trialing',
  'trial_expired',
  'active',
  'past_due',
  'grace',
  'suspended',
  'cancel_scheduled',
  'cancelled',
] as const;
export type SubscriptionState = (typeof SUBSCRIPTION_STATES)[number];

export const BILLING_CYCLES = ['monthly', 'quarterly', 'half_yearly', 'annual'] as const;
export type BillingCycle = (typeof BILLING_CYCLES)[number];
export const CYCLE_MONTHS: Record<BillingCycle, number> = { monthly: 1, quarterly: 3, half_yearly: 6, annual: 12 };

/** Platform staff: the people who sign in to the Super Admin panel. */
export const platformAdmins = fitcheq.table('platform_admins', {
  id: id(),
  email: text().notNull().unique(),
  name: text().notNull(),
  passwordHash: text('password_hash').notNull(),
  role: text().$type<PlatformRole>().notNull().default('support'),
  active: boolean().notNull().default(true),
  lastLoginAt: timestamp('last_login_at', { withTimezone: true }),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
});

/** One person, identified by mobile number. Gym owners, staff and members all become users. */
export const users = fitcheq.table('users', {
  id: id(),
  phone: text().notNull().unique(),
  name: text().notNull(),
  email: text(),
  /** Shown on the owner's workspace profile page (e.g. 'Gym manager'). */
  jobTitle: text('job_title'),
  passwordHash: text('password_hash'),
  active: boolean().notNull().default(true),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
});

/** One-time sign-in codes for members and trainers. Only a keyed hash of the code is stored. */
export const otpCodes = fitcheq.table(
  'otp_codes',
  {
    id: id(),
    phone: text().notNull(),
    codeHash: text('code_hash').notNull(),
    expiresAt: timestamp('expires_at', { withTimezone: true }).notNull(),
    attempts: integer().notNull().default(0),
    consumedAt: timestamp('consumed_at', { withTimezone: true }),
    createdAt: createdAt(),
  },
  (t) => [index('otp_codes_phone_idx').on(t.phone, t.createdAt)],
);

/** What Fitcheq sells a gym. Money is integer paise. */
export const saasPlans = fitcheq.table('saas_plans', {
  id: id(),
  code: text().notNull().unique(),
  name: text().notNull(),
  description: text().notNull().default(''),
  status: text().$type<'draft' | 'live' | 'retired'>().notNull().default('draft'),
  isPublic: boolean('is_public').notNull().default(true),
  sortOrder: integer('sort_order').notNull().default(0),
  monthlyPricePaise: bigint('monthly_price_paise', { mode: 'number' }).notNull(),
  setupFeePaise: bigint('setup_fee_paise', { mode: 'number' }).notNull().default(0),
  /** Percent off per cycle, e.g. { quarterly: 5, half_yearly: 10, annual: 20 }. */
  cycleDiscounts: jsonb('cycle_discounts').$type<Partial<Record<BillingCycle, number>>>().notNull().default({}),
  trialDays: integer('trial_days').notNull().default(14),
  /** null means unlimited. */
  maxMembers: integer('max_members'),
  maxBranches: integer('max_branches'),
  maxStaff: integer('max_staff'),
  features: jsonb().$type<string[]>().notNull().default([]),
  createdAt: createdAt(),
  updatedAt: updatedAt(),
});

/** A gym business: the unit that subscribes and is isolated. */
export const tenants = fitcheq.table(
  'tenants',
  {
    id: id(),
    name: text().notNull(),
    slug: text().notNull().unique(),
    status: text().$type<TenantStatus>().notNull().default('pending_approval'),
    legalName: text('legal_name'),
    gstin: text(),
    phone: text(),
    email: text(),
    address: text(),
    city: text(),
    state: text(),
    timezone: text().notNull().default('Asia/Kolkata'),
    source: text().$type<'admin' | 'self_signup'>().notNull().default('admin'),
    notes: text(),
    statusReason: text('status_reason'),
    approvedAt: timestamp('approved_at', { withTimezone: true }),
    suspendedAt: timestamp('suspended_at', { withTimezone: true }),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [index('tenants_status_idx').on(t.status, t.createdAt)],
);

export const branches = fitcheq.table(
  'branches',
  {
    id: id(),
    tenantId: uuid('tenant_id').notNull().references(() => tenants.id, { onDelete: 'cascade' }),
    name: text().notNull(),
    address: text(),
    city: text(),
    phone: text(),
    isPrimary: boolean('is_primary').notNull().default(false),
    active: boolean().notNull().default(true),
    createdAt: createdAt(),
  },
  (t) => [index('branches_tenant_idx').on(t.tenantId)],
);

/** A user's role at a gym. One user can hold assignments at several gyms. */
export const userAssignments = fitcheq.table(
  'user_assignments',
  {
    userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
    tenantId: uuid('tenant_id').notNull().references(() => tenants.id, { onDelete: 'cascade' }),
    role: text().$type<'owner' | 'admin' | 'accountant' | 'receptionist' | 'trainer' | 'member'>().notNull(),
    active: boolean().notNull().default(true),
    /** SHA-256 of the one-time invite token; cleared when the invite is accepted. */
    inviteTokenHash: text('invite_token_hash'),
    inviteExpiresAt: timestamp('invite_expires_at', { withTimezone: true }),
    acceptedAt: timestamp('accepted_at', { withTimezone: true }),
    createdAt: createdAt(),
  },
  (t) => [primaryKey({ columns: [t.userId, t.tenantId, t.role] }), index('assignments_tenant_idx').on(t.tenantId)],
);

/** One subscription per gym. Plan price is copied in, so later price edits never change it. */
export const subscriptions = fitcheq.table(
  'subscriptions',
  {
    id: id(),
    tenantId: uuid('tenant_id').notNull().unique().references(() => tenants.id, { onDelete: 'cascade' }),
    planId: uuid('plan_id').notNull().references(() => saasPlans.id),
    state: text().$type<SubscriptionState>().notNull(),
    cycle: text().$type<BillingCycle>().notNull().default('monthly'),
    /** Price for one full cycle, before tax. */
    cyclePricePaise: bigint('cycle_price_paise', { mode: 'number' }).notNull(),
    trialEndsOn: date('trial_ends_on'),
    currentPeriodStart: date('current_period_start'),
    currentPeriodEnd: date('current_period_end'),
    pastDueSince: date('past_due_since'),
    graceEndsOn: date('grace_ends_on'),
    cancelledAt: timestamp('cancelled_at', { withTimezone: true }),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [index('subscriptions_state_idx').on(t.state, t.currentPeriodEnd)],
);

export const subscriptionEvents = fitcheq.table(
  'subscription_events',
  {
    id: id(),
    tenantId: uuid('tenant_id').notNull().references(() => tenants.id, { onDelete: 'cascade' }),
    fromState: text('from_state'),
    toState: text('to_state').notNull(),
    reason: text().notNull(),
    actor: text().notNull(),
    createdAt: createdAt(),
  },
  (t) => [index('subscription_events_tenant_idx').on(t.tenantId, t.createdAt)],
);

export const saasInvoices = fitcheq.table(
  'saas_invoices',
  {
    id: id(),
    number: text().notNull().unique(),
    tenantId: uuid('tenant_id').notNull().references(() => tenants.id, { onDelete: 'cascade' }),
    planName: text('plan_name').notNull(),
    cycle: text().$type<BillingCycle>().notNull(),
    periodStart: date('period_start').notNull(),
    periodEnd: date('period_end').notNull(),
    subtotalPaise: bigint('subtotal_paise', { mode: 'number' }).notNull(),
    taxPercent: integer('tax_percent').notNull(),
    taxPaise: bigint('tax_paise', { mode: 'number' }).notNull(),
    totalPaise: bigint('total_paise', { mode: 'number' }).notNull(),
    status: text().$type<'open' | 'paid' | 'void'>().notNull().default('open'),
    issuedOn: date('issued_on').notNull(),
    dueOn: date('due_on').notNull(),
    paidAt: timestamp('paid_at', { withTimezone: true }),
    paymentMethod: text('payment_method'),
    paymentReference: text('payment_reference'),
    recordedBy: uuid('recorded_by').references(() => platformAdmins.id),
    createdAt: createdAt(),
  },
  (t) => [
    index('saas_invoices_tenant_idx').on(t.tenantId, t.issuedOn),
    // A gym is never billed twice for the same period.
    uniqueIndex('saas_invoices_period_uq').on(t.tenantId, t.periodStart).where(sql`status <> 'void'`),
  ],
);

/** Platform configuration, one row per key. */
export const platformSettings = fitcheq.table('platform_settings', {
  key: text().primaryKey(),
  value: jsonb().notNull(),
  updatedAt: updatedAt(),
});

/** Version policy and maintenance switch, one row per app and platform. */
export const appConfigs = fitcheq.table(
  'app_configs',
  {
    app: text().$type<'member' | 'trainer'>().notNull(),
    platform: text().$type<'android' | 'ios'>().notNull(),
    latestVersion: text('latest_version').notNull().default('1.0.0'),
    recommendedVersion: text('recommended_version').notNull().default('1.0.0'),
    minSupportedVersion: text('min_supported_version').notNull().default('1.0.0'),
    storeUrl: text('store_url').notNull().default(''),
    updateMessage: text('update_message').notNull().default('A new version is available.'),
    releaseNotes: text('release_notes').notNull().default(''),
    maintenanceEnabled: boolean('maintenance_enabled').notNull().default(false),
    maintenanceMessage: text('maintenance_message').notNull().default(''),
    updatedAt: updatedAt(),
  },
  (t) => [primaryKey({ columns: [t.app, t.platform] })],
);

/** Append-only record of who did what. */
export const auditLog = fitcheq.table(
  'audit_log',
  {
    id: id(),
    actorId: uuid('actor_id'),
    actorName: text('actor_name').notNull(),
    action: text().notNull(),
    targetType: text('target_type').notNull(),
    targetId: text('target_id'),
    tenantId: uuid('tenant_id'),
    summary: text().notNull(),
    data: jsonb(),
    createdAt: createdAt(),
  },
  (t) => [index('audit_log_created_idx').on(t.createdAt), index('audit_log_tenant_idx').on(t.tenantId, t.createdAt)],
);

/** Invoice numbers: one counter per financial year, so numbers are sequential with no gaps. */
export const invoiceCounters = fitcheq.table('invoice_counters', {
  financialYear: text('financial_year').primaryKey(),
  lastNumber: integer('last_number').notNull().default(0),
});

/* ------------------------------------------------------------------------------------------------
 * Gym tables. Every one carries tenant_id and is protected by row-level security (see the
 * `gym_rls` migration): the API runs each request as the low-privilege `fitcheq_app` role with
 * app.tenant_id set, so a bug in a query cannot read or write another gym's rows.
 * ---------------------------------------------------------------------------------------------- */

export const GYM_ROLES = ['owner', 'admin', 'accountant', 'receptionist', 'trainer', 'member'] as const;
export type GymRole = (typeof GYM_ROLES)[number];
export type DietType = 'veg' | 'non_veg';
export type WorkoutExercise = { name: string; prescription: string };
export type TemplateMeal = { slot: number; description: string; calories?: number; proteinG?: number };
export const WEEKDAYS = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'] as const;
export type Weekday = (typeof WEEKDAYS)[number];
export type DietWeek = Record<Weekday, TemplateMeal[]>;
export type DietWeeks = Record<DietType, DietWeek>;
export const FACILITY_CATEGORIES = ['Amenities', 'Cardio', 'Functional', 'Machines', 'Strength'] as const;
export type FacilityCategory = (typeof FACILITY_CATEGORIES)[number];
export type FacilityState = 'in_service' | 'new' | 'under_repair';

const tenantId = () => uuid('tenant_id').notNull().references(() => tenants.id, { onDelete: 'cascade' });

/** Trainers and other staff. Their name and phone live here, per gym, not in the shared users table. */
export const staff = fitcheq.table(
  'staff',
  {
    id: id(),
    tenantId: tenantId(),
    userId: uuid('user_id').notNull().references(() => users.id),
    role: text().$type<Exclude<GymRole, 'owner' | 'member'>>().notNull(),
    name: text().notNull(),
    phone: text().notNull(),
    email: text(),
    speciality: text(),
    bio: text(),
    /** Trainer profile: shown in the trainer directory. */
    experienceYears: integer('experience_years'),
    certification: text(),
    /** Free text such as '6–10 am, 5–8 pm'. */
    floorHours: text('floor_hours'),
    active: boolean().notNull().default(true),
    createdAt: createdAt(),
  },
  (t) => [uniqueIndex('staff_tenant_user_uq').on(t.tenantId, t.userId)],
);

export const feePlans = fitcheq.table(
  'fee_plans',
  {
    id: id(),
    tenantId: tenantId(),
    name: text().notNull(),
    months: integer().notNull(),
    pricePaise: bigint('price_paise', { mode: 'number' }).notNull(),
    active: boolean().notNull().default(true),
    createdAt: createdAt(),
  },
  (t) => [index('fee_plans_tenant_idx').on(t.tenantId)],
);

export const members = fitcheq.table(
  'members',
  {
    id: id(),
    tenantId: tenantId(),
    userId: uuid('user_id').notNull().references(() => users.id),
    branchId: uuid('branch_id').references(() => branches.id),
    memberNo: integer('member_no').notNull(),
    name: text().notNull(),
    phone: text().notNull(),
    email: text(),
    gender: text().$type<'male' | 'female' | 'other'>(),
    birthDate: date('birth_date'),
    heightCm: integer('height_cm'),
    idealWeightKg: real('ideal_weight_kg'),
    /** Weight when the member started; the first weigh-in is used when this is not set. */
    startWeightKg: real('start_weight_kg'),
    /** A fee agreed outside the fee plans (the 'Custom' plan). Used as the amount to collect when set. */
    customFeePaise: bigint('custom_fee_paise', { mode: 'number' }),
    /** The member's own target. The ideal weight is the trainer's figure. */
    targetWeightKg: real('target_weight_kg'),
    goal: text(),
    dietType: text('diet_type').$type<DietType>().notNull().default('veg'),
    trainerId: uuid('trainer_id').references(() => staff.id, { onDelete: 'set null' }),
    feePlanId: uuid('fee_plan_id').references(() => feePlans.id, { onDelete: 'set null' }),
    joinedOn: date('joined_on').notNull(),
    paidUntil: date('paid_until'),
    status: text().$type<'active' | 'frozen' | 'archived'>().notNull().default('active'),
    notes: text(),
    /** Privacy notice accepted before the member's own health data is stored. */
    consentAt: timestamp('consent_at', { withTimezone: true }),
    consentVersion: text('consent_version'),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [
    uniqueIndex('members_tenant_no_uq').on(t.tenantId, t.memberNo),
    // One person is one member of a gym once.
    uniqueIndex('members_tenant_user_uq').on(t.tenantId, t.userId),
    index('members_trainer_idx').on(t.tenantId, t.trainerId),
  ],
);

export const weightEntries = fitcheq.table(
  'weight_entries',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    onDate: date('on_date').notNull(),
    weightGrams: integer('weight_grams').notNull(),
    createdAt: createdAt(),
  },
  (t) => [uniqueIndex('weight_member_date_uq').on(t.memberId, t.onDate)],
);

export const memberPayments = fitcheq.table(
  'member_payments',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    feePlanId: uuid('fee_plan_id').references(() => feePlans.id, { onDelete: 'set null' }),
    amountPaise: bigint('amount_paise', { mode: 'number' }).notNull(),
    paidOn: date('paid_on').notNull(),
    method: text().notNull(),
    reference: text(),
    periodStart: date('period_start').notNull(),
    periodEnd: date('period_end').notNull(),
    recordedBy: uuid('recorded_by').references(() => users.id),
    createdAt: createdAt(),
  },
  (t) => [index('member_payments_idx').on(t.tenantId, t.paidOn)],
);

/** The trainer's plan for one meal of one day. Five slots: 1 breakfast … 5 dinner. */
export const mealPlanItems = fitcheq.table(
  'meal_plan_items',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    onDate: date('on_date').notNull(),
    slot: integer().notNull(),
    description: text().notNull(),
    calories: integer(),
    proteinG: real('protein_g'),
    /** When a trainer last wrote this plan; drives 'last planned' on the trainer scorecard. */
    plannedAt: timestamp('planned_at', { withTimezone: true }),
  },
  (t) => [uniqueIndex('meal_plan_uq').on(t.memberId, t.onDate, t.slot)],
);

export const mealLogs = fitcheq.table(
  'meal_logs',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    onDate: date('on_date').notNull(),
    slot: integer().notNull(),
    status: text().$type<'had' | 'skipped'>().notNull(),
    markedBy: uuid('marked_by').references(() => users.id),
    markedAt: timestamp('marked_at', { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex('meal_log_uq').on(t.memberId, t.onDate, t.slot)],
);

export const workoutPlans = fitcheq.table(
  'workout_plans',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    onDate: date('on_date').notNull(),
    title: text().notNull(),
    details: text().notNull().default(''),
    /** A short note for the member. */
    note: text(),
    plannedAt: timestamp('planned_at', { withTimezone: true }),
  },
  (t) => [uniqueIndex('workout_plan_uq').on(t.memberId, t.onDate)],
);

export const workoutLogs = fitcheq.table(
  'workout_logs',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    onDate: date('on_date').notNull(),
    status: text().$type<'done' | 'skipped'>().notNull(),
    markedBy: uuid('marked_by').references(() => users.id),
    markedAt: timestamp('marked_at', { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex('workout_log_uq').on(t.memberId, t.onDate)],
);

/** Reusable workouts and one-day diet templates the trainer copies from. */
export const workoutLibrary = fitcheq.table(
  'workout_library',
  {
    id: id(),
    tenantId: tenantId(),
    name: text().notNull(),
    /** One exercise per line. Kept in step with `exercises` for the mobile apps. */
    details: text().notNull().default(''),
    /** Training focus: Strength, Muscle gain, Fat loss or Recovery. */
    goal: text(),
    minutes: integer(),
    /** The ordered exercise sequence. */
    exercises: jsonb().$type<WorkoutExercise[]>(),
    createdAt: createdAt(),
  },
  (t) => [index('workout_library_idx').on(t.tenantId)],
);

export const dietTemplates = fitcheq.table(
  'diet_templates',
  {
    id: id(),
    tenantId: tenantId(),
    name: text().notNull(),
    dietType: text('diet_type').$type<DietType>().notNull(),
    meals: jsonb().$type<{ slot: number; description: string; calories?: number; proteinG?: number }[]>().notNull(),
    /** Weekly plan for both variants: a day-by-day template. When set, `meals` and `dietType` mirror the first filled day. */
    weeks: jsonb().$type<DietWeeks>(),
    createdAt: createdAt(),
  },
  (t) => [index('diet_templates_idx').on(t.tenantId)],
);

/** Named weekly schedules that place library workouts on weekdays. `days` is Monday to Sunday: a library workout id or null for rest. */
export const workoutWeekTemplates = fitcheq.table(
  'workout_week_templates',
  {
    id: id(),
    tenantId: tenantId(),
    name: text().notNull(),
    days: jsonb().$type<(string | null)[]>().notNull(),
    createdAt: createdAt(),
    updatedAt: updatedAt(),
  },
  (t) => [index('workout_week_templates_idx').on(t.tenantId)],
);

/** A reminder a trainer sent to a member who has been away. */
export const reminders = fitcheq.table(
  'reminders',
  {
    id: id(),
    tenantId: tenantId(),
    memberId: uuid('member_id').notNull().references(() => members.id, { onDelete: 'cascade' }),
    sentBy: uuid('sent_by').references(() => users.id),
    /** 'workouts' (default), 'payment' or 'general'. Payment reminders do not count towards a trainer's score. */
    topic: text(),
    message: text().notNull(),
    sentAt: timestamp('sent_at', { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [index('reminders_member_idx').on(t.memberId, t.sentAt)],
);

/** Per-gym sequential member numbers. */
export const memberCounters = fitcheq.table('member_counters', {
  tenantId: uuid('tenant_id').primaryKey().references(() => tenants.id, { onDelete: 'cascade' }),
  lastNumber: integer('last_number').notNull().default(0),
});

export type DayHours = { closed: boolean; sessions: { open: string; close: string }[] };
export type WeekHours = Record<'mon' | 'tue' | 'wed' | 'thu' | 'fri' | 'sat' | 'sun', DayHours>;

/** One row per gym: contact details and opening hours. The gym's name and city stay with the platform record. */
export const gymProfile = fitcheq.table('gym_profile', {
  tenantId: uuid('tenant_id').primaryKey().references(() => tenants.id, { onDelete: 'cascade' }),
  phone: text(),
  address: text(),
  about: text(),
  hours: jsonb().$type<WeekHours>(),
  updatedAt: updatedAt(),
});

/** Facilities and equipment the gym lists for its members, with whether each one works. */
export const facilities = fitcheq.table(
  'facilities',
  {
    id: id(),
    tenantId: tenantId(),
    name: text().notNull(),
    /** Kept for the mobile apps: 'working' for in-service and new items, 'under_repair' otherwise. `state` is the full value. */
    status: text().$type<'working' | 'under_repair'>().notNull().default('working'),
    notes: text(),
    category: text().$type<FacilityCategory>().notNull().default('Amenities'),
    quantity: integer().notNull().default(1),
    state: text().$type<FacilityState>().notNull().default('in_service'),
    createdAt: createdAt(),
  },
  (t) => [index('facilities_tenant_idx').on(t.tenantId)],
);

/** Messages and events the gym posts to its members. */
export const gymPosts = fitcheq.table(
  'gym_posts',
  {
    id: id(),
    tenantId: tenantId(),
    kind: text().$type<'message' | 'event'>().notNull(),
    title: text().notNull(),
    body: text().notNull().default(''),
    eventOn: date('event_on'),
    createdBy: uuid('created_by').references(() => users.id),
    createdAt: createdAt(),
  },
  (t) => [index('gym_posts_tenant_idx').on(t.tenantId, t.createdAt)],
);

/** A member, trainer or staff member asking the gym to delete their account. The gym decides. */
export const deletionRequests = fitcheq.table(
  'deletion_requests',
  {
    id: id(),
    tenantId: tenantId(),
    userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
    role: text().notNull(),
    profileId: uuid('profile_id'),
    personName: text('person_name').notNull(),
    reason: text(),
    status: text().$type<'open' | 'done' | 'ignored'>().notNull().default('open'),
    createdAt: createdAt(),
    resolvedAt: timestamp('resolved_at', { withTimezone: true }),
  },
  (t) => [index('deletion_requests_tenant_idx').on(t.tenantId, t.status)],
);

export const GYM_TABLES = [
  'staff', 'fee_plans', 'members', 'weight_entries', 'member_payments', 'meal_plan_items', 'meal_logs',
  'workout_plans', 'workout_logs', 'workout_library', 'diet_templates', 'reminders', 'member_counters',
  'facilities', 'gym_posts', 'deletion_requests', 'workout_week_templates',
] as const;
