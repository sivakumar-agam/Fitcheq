import { z } from 'zod';

/** Every platform setting, its shape and its default. Stored one row per key. */
export const settingsSchemas = {
  billing: z.object({
    gstPercent: z.number().int().min(0).max(40).default(18),
    invoicePrefix: z.string().trim().min(1).max(8).default('FQ'),
    invoiceDueDays: z.number().int().min(0).max(60).default(7),
    renewalLeadDays: z.number().int().min(0).max(30).default(7),
    pastDueDays: z.number().int().min(0).max(60).default(7),
    graceDays: z.number().int().min(0).max(60).default(7),
  }),
  onboarding: z.object({
    selfSignupEnabled: z.boolean().default(true),
    requireApproval: z.boolean().default(true),
    defaultPlanCode: z.string().trim().max(40).default('starter'),
    inviteExpiryDays: z.number().int().min(1).max(30).default(7),
  }),
  company: z.object({
    legalName: z.string().trim().max(200).default(''),
    gstin: z.string().trim().max(15).default(''),
    address: z.string().trim().max(500).default(''),
    supportEmail: z.string().trim().max(200).default(''),
    supportPhone: z.string().trim().max(20).default(''),
  }),
  features: z.object({
    onlinePayments: z.boolean().default(false),
    qrCheckIn: z.boolean().default(false),
    classBooking: z.boolean().default(false),
    whatsappNotifications: z.boolean().default(false),
    smsNotifications: z.boolean().default(false),
  }),
} as const;

export type SettingsKey = keyof typeof settingsSchemas;
export type Settings = { [K in SettingsKey]: z.infer<(typeof settingsSchemas)[K]> };
export const SETTINGS_KEYS = Object.keys(settingsSchemas) as SettingsKey[];
