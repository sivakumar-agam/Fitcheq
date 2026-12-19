import { z } from 'zod';
import { BILLING_CYCLES, PLATFORM_ROLES, TENANT_STATUSES } from '../db/schema';

export const uuid = z.uuid();
const text = (max: number) => z.string().trim().min(1).max(max);
const optionalText = (max: number) => z.string().trim().max(max).optional();

/** An Indian mobile number in any common form, stored as +91XXXXXXXXXX. */
export const phone = z
  .string()
  .transform((v) => v.replace(/[\s-]/g, '').replace(/^(\+91|91|0)(?=\d{10}$)/, ''))
  .refine((v) => /^[6-9]\d{9}$/.test(v), 'Enter a valid 10-digit mobile number')
  .transform((v) => `+91${v}`);

export const password = z.string().min(10, 'Use at least 10 characters').max(200);
export const cycle = z.enum(BILLING_CYCLES);

export const signInSchema = z.object({ email: z.email().max(200), password: z.string().min(1).max(200) });
export const changePasswordSchema = z.object({ currentPassword: z.string().min(1).max(200), newPassword: password });

const gymFields = {
  name: text(120),
  legalName: optionalText(200),
  gstin: z
    .string()
    .trim()
    .toUpperCase()
    .regex(/^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]$/, 'Enter a valid 15-character GSTIN')
    .optional(),
  phone: phone.optional(),
  email: z.email().max(200).optional(),
  address: optionalText(500),
  city: optionalText(80),
  state: optionalText(80),
  notes: optionalText(2000),
};

export const onboardGymSchema = z.object({
  gym: z.object(gymFields),
  owner: z.object({ name: text(120), phone, email: z.email().max(200).transform((v) => v.trim().toLowerCase()) }),
  planId: uuid,
  cycle: cycle.default('monthly'),
  /** Overrides the plan's trial length for this gym. */
  trialDays: z.number().int().min(0).max(365).optional(),
});
export type OnboardGym = z.infer<typeof onboardGymSchema>;

export const updateGymSchema = z.object(gymFields).partial();
export const reasonSchema = z.object({ reason: text(500) });
export const listGymsSchema = z.object({
  status: z.enum(TENANT_STATUSES).optional(),
  q: z.string().trim().max(100).optional(),
});

export const changePlanSchema = z.object({ planId: uuid, cycle });
export const extendTrialSchema = z.object({ days: z.number().int().min(1).max(365) });
export const markPaidSchema = z.object({
  method: z.enum(['upi', 'bank_transfer', 'cash', 'cheque', 'card', 'other']),
  reference: optionalText(120),
});
export const listInvoicesSchema = z.object({
  status: z.enum(['open', 'paid', 'void']).optional(),
  tenantId: uuid.optional(),
  limit: z.coerce.number().int().min(1).max(200).default(100),
});

const planFields = {
  name: text(80),
  description: z.string().trim().max(500),
  status: z.enum(['draft', 'live', 'retired']),
  isPublic: z.boolean(),
  sortOrder: z.number().int().min(0).max(1000),
  monthlyPricePaise: z.number().int().min(0).max(100_000_000),
  setupFeePaise: z.number().int().min(0).max(100_000_000),
  cycleDiscounts: z.object({
    quarterly: z.number().int().min(0).max(90).optional(),
    half_yearly: z.number().int().min(0).max(90).optional(),
    annual: z.number().int().min(0).max(90).optional(),
  }),
  trialDays: z.number().int().min(0).max(365),
  maxMembers: z.number().int().min(1).nullable(),
  maxBranches: z.number().int().min(1).nullable(),
  maxStaff: z.number().int().min(1).nullable(),
  features: z.array(z.string().trim().min(1).max(120)).max(40),
};
export const createPlanSchema = z.object({
  code: z.string().trim().toLowerCase().regex(/^[a-z][a-z0-9_-]{1,39}$/, 'Use lowercase letters, digits, - or _'),
  ...planFields,
});
export const updatePlanSchema = z.object(planFields).partial();

const version = z.string().trim().regex(/^\d+\.\d+\.\d+$/, 'Use a version like 1.4.0');
export const appConfigSchema = z.object({
  latestVersion: version,
  recommendedVersion: version,
  minSupportedVersion: version,
  storeUrl: z.union([z.literal(''), z.url().max(500)]),
  updateMessage: z.string().trim().max(300),
  releaseNotes: z.string().trim().max(4000),
  maintenanceEnabled: z.boolean(),
  maintenanceMessage: z.string().trim().max(300),
});
export const appParam = z.enum(['member', 'trainer']);
export const platformParam = z.enum(['android', 'ios']);
export const appConfigQuerySchema = z.object({ app: appParam, platform: platformParam, version: version.optional() });

export const createAdminSchema = z.object({
  name: text(120),
  email: z.email().max(200).transform((v) => v.toLowerCase()),
  role: z.enum(PLATFORM_ROLES),
  password,
});
export const updateAdminSchema = z
  .object({ name: text(120), role: z.enum(PLATFORM_ROLES), active: z.boolean(), password })
  .partial();

export const auditQuerySchema = z.object({
  tenantId: uuid.optional(),
  before: z.coerce.date().optional(),
  limit: z.coerce.number().int().min(1).max(200).default(50),
});

export const signupSchema = z.object({
  gymName: text(120),
  city: text(80),
  ownerName: text(120),
  phone,
  email: z.email().max(200).transform((v) => v.trim().toLowerCase()),
  planCode: z.string().trim().max(40).optional(),
});
export const acceptInviteSchema = z.object({ token: z.string().min(20).max(200), password });
