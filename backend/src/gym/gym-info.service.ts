import { BadRequestException, ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, asc, desc, eq, gte, or } from 'drizzle-orm';
import { z } from 'zod';
import { addDays, today } from '../common/dates';
import type { Database } from '../db/database';
import { deletionRequests, facilities, FACILITY_CATEGORIES, gymPosts, gymProfile, staff, tenants, users, type DayHours, type FacilityState, type WeekHours } from '../db/schema';
import { clearAuthCache, type GymUser } from './gym-auth';
import { RULES } from './coaching.logic';
import { legacyStatus, MEAL_SLOTS, STATE_LABELS } from './library.logic';
import * as s from './gym.schemas';
import { PeopleService } from './people.service';
import { TenantDb } from './tenant-db';

export const DAYS = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'] as const;
const WEEK_ORDER = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'] as const;
const WEEK_NAMES = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/** The hours as the console's form holds them: one row per weekday, a morning and an evening session. */
function toSchedule(hours: WeekHours) {
  return WEEK_ORDER.map((key, i) => {
    const d = hours[key];
    return {
      day: WEEK_NAMES[i], key, closed: d.closed,
      opens: d.sessions[0]?.open ?? '', closes: d.sessions[0]?.close ?? '',
      eveningOpens: d.sessions[1]?.open ?? '', eveningCloses: d.sessions[1]?.close ?? '',
    };
  });
}
function fromSchedule(rows: NonNullable<z.infer<typeof s.gymProfileSchema>['schedule']>): WeekHours {
  const week = {} as WeekHours;
  rows.forEach((r, i) => {
    const sessions = [];
    if (!r.closed) {
      if (r.opens || r.closes) sessions.push({ open: r.opens, close: r.closes });
      if (r.eveningOpens || r.eveningCloses) sessions.push({ open: r.eveningOpens, close: r.eveningCloses });
    }
    week[WEEK_ORDER[i]] = { closed: r.closed, sessions };
  });
  return week;
}

/** Draft wording. It has not been reviewed by a lawyer: the gym or Fitcheq must approve the final text. */
export const PRIVACY_NOTICE = {
  version: '2026-12-draft',
  title: 'How your gym uses your health information',
  text:
    'Your gym stores your weight, height, goal, diet type and the meals and workouts you tick off, so your trainer can plan and follow your progress. ' +
    'Your trainer and the gym staff can see this information. It is not shared with other gyms or sold. ' +
    'You can ask your gym to delete your account at any time from the app.',
};

const closedDay = (): DayHours => ({ closed: true, sessions: [] });
const emptyWeek = (): WeekHours => ({ mon: closedDay(), tue: closedDay(), wed: closedDay(), thu: closedDay(), fri: closedDay(), sat: closedDay(), sun: closedDay() });

/** India time, the gym's day. */
function istNow(now = new Date()) {
  const ist = new Date(now.getTime() + 5.5 * 3_600_000);
  return { day: DAYS[ist.getUTCDay()], minutes: ist.getUTCHours() * 60 + ist.getUTCMinutes() };
}
const toMin = (t: string) => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));

export function openNow(hours: WeekHours | null, now = new Date()): { open: boolean; label: string } {
  if (!hours) return { open: false, label: 'Opening hours not set' };
  const { day, minutes } = istNow(now);
  const d = hours[day];
  if (d.closed || !d.sessions.length) return { open: false, label: 'Closed today' };
  for (const x of d.sessions) {
    if (minutes >= toMin(x.open) && minutes < toMin(x.close)) return { open: true, label: `Open until ${x.close}` };
  }
  const next = d.sessions.find((x) => toMin(x.open) > minutes);
  return { open: false, label: next ? `Closed now, opens at ${next.open}` : 'Closed for today' };
}

/** A facility row with the console's wording for its state. `status` stays for the mobile apps. */
const facilityOut = (row: typeof facilities.$inferSelect) => ({ ...row, stateLabel: STATE_LABELS[row.state] });

@Injectable()
export class GymInfoService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly tdb: TenantDb,
    private readonly people: PeopleService,
  ) {}

  /* ------------------------------------------------------------------ gym details and hours */

  async gym(user: GymUser) {
    const [tenant] = await this.db.select({ name: tenants.name, city: tenants.city }).from(tenants).where(eq(tenants.id, user.tenantId));
    const profile = await this.tdb.run(user, async (tx) => (await tx.select().from(gymProfile).where(eq(gymProfile.tenantId, user.tenantId)))[0]);
    const hours = profile?.hours ?? null;
    return {
      name: tenant?.name ?? '',
      city: tenant?.city ?? null,
      phone: profile?.phone ?? null,
      address: profile?.address ?? null,
      about: profile?.about ?? null,
      hours: hours ?? emptyWeek(),
      /** The same hours as one row per weekday, in the shape of the console's form. */
      schedule: toSchedule(hours ?? emptyWeek()),
      hoursSet: !!hours,
      openNow: openNow(hours),
      timezone: 'Asia/Kolkata',
    };
  }

  async updateGym(user: GymUser, input: z.infer<typeof s.gymProfileSchema>) {
    const { name, schedule, ...rest } = input;
    const changes: Partial<typeof gymProfile.$inferInsert> = { ...rest };
    if (schedule) {
      if (schedule.length !== 7) throw new BadRequestException('Send all seven days, Monday first');
      const parsed = s.weekHoursSchema.safeParse(fromSchedule(schedule));
      if (!parsed.success) throw new BadRequestException(parsed.error.issues[0]?.message ?? 'Check the opening hours');
      changes.hours = parsed.data;
    }
    if (name) await this.db.update(tenants).set({ name, updatedAt: new Date() }).where(eq(tenants.id, user.tenantId));
    await this.tdb.run(user, (tx) =>
      tx
        .insert(gymProfile)
        .values({ tenantId: user.tenantId, ...changes })
        .onConflictDoUpdate({ target: gymProfile.tenantId, set: { ...changes, updatedAt: new Date() } }),
    );
    clearAuthCache();
    return this.gym(user);
  }

  /* ------------------------------------------------------------------ the signed-in person's workspace profile */

  async accountProfile(user: GymUser) {
    const [row] = await this.db.select({ name: users.name, email: users.email, jobTitle: users.jobTitle, phone: users.phone }).from(users).where(eq(users.id, user.id));
    const [tenant] = await this.db.select({ name: tenants.name }).from(tenants).where(eq(tenants.id, user.tenantId));
    return {
      displayName: user.role === 'owner' ? (row?.name ?? user.name) : user.name,
      jobTitle: row?.jobTitle ?? '',
      contactEmail: row?.email ?? '',
      mobile: row?.phone ?? user.phone,
      role: user.role,
      gymName: tenant?.name ?? '',
    };
  }

  async updateAccountProfile(user: GymUser, input: z.infer<typeof s.accountProfileSchema>) {
    const changes: Partial<typeof users.$inferInsert> = {};
    if (input.displayName !== undefined) changes.name = input.displayName;
    if (input.jobTitle !== undefined) changes.jobTitle = input.jobTitle || null;
    if (input.contactEmail !== undefined) {
      // The owner signs in with this email, so it cannot be left empty.
      if (!input.contactEmail && user.role === 'owner') throw new BadRequestException('The owner email is used to sign in, so it cannot be empty');
      changes.email = input.contactEmail ? input.contactEmail.trim().toLowerCase() : null;
    }
    if (Object.keys(changes).length) {
      await this.db.update(users).set({ ...changes, updatedAt: new Date() }).where(eq(users.id, user.id));
      // A trainer's or admin's name is kept per gym as well.
      if (changes.name && user.profileId) await this.db.update(staff).set({ name: changes.name }).where(and(eq(staff.id, user.profileId), eq(staff.tenantId, user.tenantId)));
      clearAuthCache();
    }
    return this.accountProfile(user);
  }

  /** The fixed lists and wording the console uses, so no screen has to hard-code them. */
  meta() {
    return {
      timezone: 'Asia/Kolkata',
      mealSlots: MEAL_SLOTS,
      weekdays: WEEK_ORDER.map((key, i) => ({ key, label: WEEK_NAMES[i] })),
      dietTypes: [{ value: 'veg', label: 'Vegetarian', short: 'Veg' }, { value: 'non_veg', label: 'Non-vegetarian', short: 'Non-veg' }],
      workoutFocuses: s.WORKOUT_FOCUSES,
      memberGoals: ['Lose weight', 'Build muscle', 'Improve fitness', 'Maintain weight'],
      facilityCategories: FACILITY_CATEGORIES,
      facilityStates: (Object.keys(STATE_LABELS) as FacilityState[]).map((value) => ({ value, label: STATE_LABELS[value] })),
      paymentMethods: [
        { value: 'upi', label: 'UPI' }, { value: 'cash', label: 'Cash' }, { value: 'card', label: 'Card' }, { value: 'other', label: 'Other' },
        { value: 'bank_transfer', label: 'Bank transfer' }, { value: 'cheque', label: 'Cheque' },
      ],
      membershipStatuses: [{ value: 'paid', label: 'Paid' }, { value: 'overdue', label: 'Overdue' }, { value: 'due_soon', label: 'Due soon' }, { value: 'not_set', label: 'Not set' }],
      coachingStatuses: ['On track', 'Needs attention', 'At risk', 'Getting started'],
      rules: {
        onTrackPercent: RULES.onTrackPercent, atRiskPercent: RULES.atRiskPercent, awayDays: RULES.awayDays, atRiskAwayDays: RULES.atRiskAwayDays,
        seenWithinDays: RULES.seenWithinDays, feeDueSoonDays: RULES.feeDueSoonDays,
      },
      scoreWeights: [
        { key: 'plansReady', label: 'Plans set for the next 3 days', percent: RULES.scoreWeights.plansReady },
        { key: 'awayReminded', label: 'Away clients reminded within 3 days', percent: RULES.scoreWeights.awayReminded },
        { key: 'workoutsDone', label: 'Client workouts done', percent: RULES.scoreWeights.workoutsDone },
        { key: 'mealsHad', label: 'Client meals had', percent: RULES.scoreWeights.mealsHad },
      ],
    };
  }

  /* ------------------------------------------------------------------ facilities */

  listFacilities(user: GymUser) {
    return this.tdb.run(user, async (tx) => (await tx.select().from(facilities).where(eq(facilities.tenantId, user.tenantId)).orderBy(asc(facilities.name))).map(facilityOut));
  }
  /** Counts for the header cards and the category list: entries, total quantity, items under repair. */
  facilitySummary(user: GymUser) {
    return this.tdb.run(user, async (tx) => {
      const rows = await tx.select().from(facilities).where(eq(facilities.tenantId, user.tenantId));
      const byCategory = Object.fromEntries(FACILITY_CATEGORIES.map((c) => [c, rows.filter((r) => r.category === c).length]));
      return {
        entries: rows.length,
        totalQuantity: rows.reduce((n, r) => n + r.quantity, 0),
        underRepair: rows.filter((r) => r.state === 'under_repair').length,
        byCategory,
      };
    });
  }
  addFacility(user: GymUser, input: z.infer<typeof s.facilitySchema>) {
    const { status, state: given, ...rest } = input;
    const state: FacilityState = given ?? (status === 'under_repair' ? 'under_repair' : 'in_service');
    return this.tdb.run(user, async (tx) => facilityOut((await tx.insert(facilities).values({ ...rest, state, status: legacyStatus(state), tenantId: user.tenantId }).returning())[0]));
  }
  updateFacility(user: GymUser, id: string, changes: z.infer<typeof s.updateFacilitySchema>) {
    const { status, state: given, ...rest } = changes;
    const state: FacilityState | undefined = given ?? (status === undefined ? undefined : status === 'under_repair' ? 'under_repair' : 'in_service');
    return this.tdb.run(user, async (tx) => {
      const set = { ...rest, ...(state ? { state, status: legacyStatus(state) } : {}) };
      if (!Object.keys(set).length) throw new BadRequestException('Nothing to change');
      const [row] = await tx.update(facilities).set(set).where(and(eq(facilities.tenantId, user.tenantId), eq(facilities.id, id))).returning();
      if (!row) throw new NotFoundException('Facility not found');
      return facilityOut(row);
    });
  }
  async deleteFacility(user: GymUser, id: string) {
    await this.tdb.run(user, async (tx) => {
      const gone = await tx.delete(facilities).where(and(eq(facilities.tenantId, user.tenantId), eq(facilities.id, id))).returning({ id: facilities.id });
      if (!gone.length) throw new NotFoundException('Facility not found');
    });
  }

  /* ------------------------------------------------------------------ messages and events */

  /** Events from yesterday on, soonest first, and the latest messages. */
  listPosts(user: GymUser, kind?: 'message' | 'event') {
    return this.tdb.run(user, (tx) =>
      tx
        .select()
        .from(gymPosts)
        .where(
          and(
            eq(gymPosts.tenantId, user.tenantId),
            kind ? eq(gymPosts.kind, kind) : undefined,
            or(eq(gymPosts.kind, 'message'), gte(gymPosts.eventOn, addDays(today(), -1))),
          ),
        )
        .orderBy(asc(gymPosts.eventOn), desc(gymPosts.createdAt))
        .limit(60),
    );
  }
  addPost(user: GymUser, input: z.infer<typeof s.postSchema>) {
    return this.tdb.run(user, async (tx) => (await tx.insert(gymPosts).values({ ...input, eventOn: input.kind === 'event' ? input.eventOn : null, tenantId: user.tenantId, createdBy: user.id }).returning())[0]);
  }
  async deletePost(user: GymUser, id: string) {
    await this.tdb.run(user, async (tx) => {
      const gone = await tx.delete(gymPosts).where(and(eq(gymPosts.tenantId, user.tenantId), eq(gymPosts.id, id))).returning({ id: gymPosts.id });
      if (!gone.length) throw new NotFoundException('Not found');
    });
  }

  /* ------------------------------------------------------------------ account deletion requests */

  async requestDeletion(user: GymUser, reason?: string) {
    return this.tdb.run(user, async (tx) => {
      const [open] = await tx
        .select()
        .from(deletionRequests)
        .where(and(eq(deletionRequests.tenantId, user.tenantId), eq(deletionRequests.userId, user.id), eq(deletionRequests.status, 'open')));
      if (open) return open;
      const [row] = await tx
        .insert(deletionRequests)
        .values({ tenantId: user.tenantId, userId: user.id, role: user.role, profileId: user.profileId, personName: user.name, reason })
        .returning();
      return row;
    });
  }

  listDeletionRequests(user: GymUser, status: 'open' | 'done' | 'ignored' = 'open') {
    return this.tdb.run(user, (tx) =>
      tx.select().from(deletionRequests).where(and(eq(deletionRequests.tenantId, user.tenantId), eq(deletionRequests.status, status))).orderBy(desc(deletionRequests.createdAt)),
    );
  }

  /** "done" removes the person from the gym the same way the owner would: members are archived, staff are switched off. */
  async resolveDeletion(user: GymUser, id: string, status: 'done' | 'ignored') {
    const [request] = await this.tdb.run(user, (tx) => tx.select().from(deletionRequests).where(and(eq(deletionRequests.tenantId, user.tenantId), eq(deletionRequests.id, id))));
    if (!request) throw new NotFoundException('Request not found');
    if (request.status !== 'open') throw new ConflictException('This request has already been handled');
    if (status === 'done' && request.profileId) {
      if (request.role === 'member') await this.people.archiveMember(user, request.profileId);
      else if (request.role !== 'owner') await this.people.updateStaff(user, request.profileId, { active: false });
    }
    await this.tdb.run(user, (tx) => tx.update(deletionRequests).set({ status, resolvedAt: new Date() }).where(eq(deletionRequests.id, id)));
    return { id, status };
  }
}
