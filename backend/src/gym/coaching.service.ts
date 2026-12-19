import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { and, asc, desc, eq, gte, inArray, isNull, lte, ne, notInArray, or, sql } from 'drizzle-orm';
import { z } from 'zod';
import { addDays, today } from '../common/dates';
import {
  dietTemplates, mealLogs, mealPlanItems, members, memberPayments, reminders, staff, WEEKDAYS, workoutLibrary, workoutLogs, workoutPlans, workoutWeekTemplates,
} from '../db/schema';
import {
  clientStatus, COACHING_LABELS, daysAway, feeState, membership, percent, targetProgress, trainerScore, RULES, type ClientStats, type ClientStatus,
} from './coaching.logic';
import { detailsToExercises, exercisesToDetails, mirrorOf, weeksFromMeals, weeksOf } from './library.logic';
import type { GymUser } from './gym-auth';
import * as s from './gym.schemas';
import { memberScope, requireMember } from './people.service';
import { TenantDb } from './tenant-db';

type Tx = Parameters<Parameters<TenantDb['run']>[1]>[0];
const workoutOut = (row: typeof workoutLibrary.$inferSelect) => ({ ...row, exercises: row.exercises ?? detailsToExercises(row.details) });
const dietPlanOut = (row: typeof dietTemplates.$inferSelect) => ({ id: row.id, name: row.name, weeks: weeksOf(row), createdAt: row.createdAt });
const weekOut = (row: typeof workoutWeekTemplates.$inferSelect) => ({ ...row, scheduledDays: row.days.filter(Boolean).length });
const MAX_RANGE_DAYS = 45;
/** Marks can be made for today and the 7 days before it (BRD M2). */
const MARK_BACK_DAYS = 7;

const daysBetween = (from: string, to: string) => Math.round((Date.parse(`${to}T00:00:00Z`) - Date.parse(`${from}T00:00:00Z`)) / 86_400_000);
const URGENCY: Record<ClientStatus, number> = { at_risk: 0, away: 1, needs_attention: 2, getting_started: 3, on_track: 4 };

@Injectable()
export class CoachingService {
  constructor(private readonly tdb: TenantDb) {}

  /* ------------------------------------------------------------------ plans */

  /** One day-by-day view of the plan and the marks, for the trainer's editor and the member's app. */
  async plan(user: GymUser, memberId: string, range: z.infer<typeof s.rangeSchema>) {
    const now = today();
    const from = range.from ?? (user.role === 'member' ? addDays(now, -MARK_BACK_DAYS) : now);
    const to = range.to ?? addDays(from, 13);
    if (to < from || daysBetween(from, to) > MAX_RANGE_DAYS) throw new BadRequestException(`Ask for at most ${MAX_RANGE_DAYS} days at a time`);
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      const [meals, mealMarks, workouts, workoutMarks] = await Promise.all([
        tx.select().from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), gte(mealPlanItems.onDate, from), lte(mealPlanItems.onDate, to))).orderBy(asc(mealPlanItems.slot)),
        tx.select().from(mealLogs).where(and(eq(mealLogs.memberId, member.id), gte(mealLogs.onDate, from), lte(mealLogs.onDate, to))),
        tx.select().from(workoutPlans).where(and(eq(workoutPlans.memberId, member.id), gte(workoutPlans.onDate, from), lte(workoutPlans.onDate, to))),
        tx.select().from(workoutLogs).where(and(eq(workoutLogs.memberId, member.id), gte(workoutLogs.onDate, from), lte(workoutLogs.onDate, to))),
      ]);
      const days = [];
      for (let d = from; d <= to; d = addDays(d, 1)) {
        days.push({
          date: d,
          meals: meals.filter((m) => m.onDate === d).map((m) => ({
            slot: m.slot, description: m.description, calories: m.calories, proteinG: m.proteinG,
            status: mealMarks.find((l) => l.onDate === d && l.slot === m.slot)?.status ?? null,
          })),
          workout: (() => {
            const w = workouts.find((x) => x.onDate === d);
            return w ? { title: w.title, details: w.details, note: w.note, status: workoutMarks.find((l) => l.onDate === d)?.status ?? null } : null;
          })(),
        });
      }
      return { memberId: member.id, dietType: member.dietType, days };
    });
  }

  private async replaceMeals(tx: Tx, user: GymUser, memberId: string, date: string, meals: z.infer<typeof s.mealPlanSchema>['meals']) {
    const slots = meals.map((m) => m.slot);
    if (new Set(slots).size !== slots.length) throw new BadRequestException('Each meal slot can be used once a day');
    await tx.delete(mealPlanItems).where(and(eq(mealPlanItems.memberId, memberId), eq(mealPlanItems.onDate, date)));
    if (meals.length) await tx.insert(mealPlanItems).values(meals.map((m) => ({ ...m, tenantId: user.tenantId, memberId, onDate: date, plannedAt: new Date() })));
    // Marks for a slot that no longer exists would count against the member for nothing: drop them.
    await tx.delete(mealLogs).where(and(eq(mealLogs.memberId, memberId), eq(mealLogs.onDate, date), slots.length ? notInArray(mealLogs.slot, slots) : undefined));
  }

  private async replaceWorkout(tx: Tx, user: GymUser, memberId: string, date: string, workout: z.infer<typeof s.workoutPlanSchema>) {
    if (!workout) {
      await tx.delete(workoutPlans).where(and(eq(workoutPlans.memberId, memberId), eq(workoutPlans.onDate, date)));
      await tx.delete(workoutLogs).where(and(eq(workoutLogs.memberId, memberId), eq(workoutLogs.onDate, date)));
      return;
    }
    await tx
      .insert(workoutPlans)
      .values({ tenantId: user.tenantId, memberId, onDate: date, title: workout.title, details: workout.details, note: workout.note ?? null, plannedAt: new Date() })
      .onConflictDoUpdate({ target: [workoutPlans.memberId, workoutPlans.onDate], set: { title: workout.title, details: workout.details, note: workout.note ?? null, plannedAt: new Date() } });
  }

  async setMeals(user: GymUser, memberId: string, date: string, input: z.infer<typeof s.mealPlanSchema>) {
    await this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      await this.replaceMeals(tx, user, member.id, date, input.meals);
    });
  }

  async setWorkout(user: GymUser, memberId: string, date: string, workout: z.infer<typeof s.workoutPlanSchema>) {
    await this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      await this.replaceWorkout(tx, user, member.id, date, workout);
    });
  }

  /** Saves a day's meals and workout in one step: the 'Save day' button. */
  async setDay(user: GymUser, memberId: string, date: string, input: z.infer<typeof s.dayPlanSchema>) {
    await this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      await this.replaceMeals(tx, user, member.id, date, input.meals);
      await this.replaceWorkout(tx, user, member.id, date, input.workout);
    });
  }

  /** Copies one day's meals and workout onto other days. Marks on the target days are never touched. */
  async copyDay(user: GymUser, memberId: string, input: z.infer<typeof s.copyDaySchema>) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      const [meals, [workout]] = await Promise.all([
        tx.select().from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), eq(mealPlanItems.onDate, input.fromDate))),
        tx.select().from(workoutPlans).where(and(eq(workoutPlans.memberId, member.id), eq(workoutPlans.onDate, input.fromDate))),
      ]);
      if (!meals.length && !workout) throw new BadRequestException('The day you are copying from has no plan');
      const copied: string[] = [];
      const skipped: string[] = [];
      for (const date of [...new Set(input.toDates)].filter((d) => d !== input.fromDate)) {
        const [hasMeals, hasWorkout] = await Promise.all([
          tx.select({ id: mealPlanItems.id }).from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), eq(mealPlanItems.onDate, date))).limit(1),
          tx.select({ id: workoutPlans.id }).from(workoutPlans).where(and(eq(workoutPlans.memberId, member.id), eq(workoutPlans.onDate, date))).limit(1),
        ]);
        if ((hasMeals.length || hasWorkout.length) && !input.overwrite) {
          skipped.push(date);
          continue;
        }
        await this.replaceMeals(tx, user, member.id, date, meals.map((m) => ({ slot: m.slot, description: m.description, calories: m.calories ?? undefined, proteinG: m.proteinG ?? undefined })));
        await this.replaceWorkout(tx, user, member.id, date, workout ? { title: workout.title, details: workout.details, note: workout.note ?? undefined } : null);
        copied.push(date);
      }
      return { copied, skipped };
    });
  }

  /**
   * Puts a template's meals onto the member's days. A weekly template gives each date the meals of its weekday,
   * from the chosen diet (default: the member's own); a one-day template gives every date the same meals.
   */
  async applyTemplate(user: GymUser, memberId: string, input: z.infer<typeof s.applyTemplateSchema>) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      const [template] = await tx.select().from(dietTemplates).where(and(eq(dietTemplates.tenantId, user.tenantId), eq(dietTemplates.id, input.templateId)));
      if (!template) throw new NotFoundException('Template not found');
      const variant = input.variant ?? member.dietType;
      const applied: string[] = [];
      const skipped: string[] = [];
      const empty: string[] = [];
      for (let i = 0; i < input.days; i++) {
        const date = addDays(input.startDate, i);
        const meals = template.weeks ? template.weeks[variant][WEEKDAYS[(new Date(`${date}T00:00:00Z`).getUTCDay() + 6) % 7]] : template.meals;
        if (!meals.length) {
          empty.push(date);
          continue;
        }
        const [existing] = await tx.select({ id: mealPlanItems.id }).from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), eq(mealPlanItems.onDate, date))).limit(1);
        if (existing && !input.overwrite) {
          skipped.push(date);
          continue;
        }
        await this.replaceMeals(tx, user, member.id, date, meals);
        applied.push(date);
      }
      if (!applied.length && !skipped.length && empty.length) throw new BadRequestException('This variant has no meals for the selected weekday.');
      return { applied, skipped, empty };
    });
  }

  /* ------------------------------------------------------------------ marking */

  private checkMarkDate(date: string) {
    const now = today();
    if (date > now) throw new BadRequestException('You cannot mark a day that has not happened yet');
    if (date < addDays(now, -MARK_BACK_DAYS)) throw new BadRequestException(`Marks can be made for the last ${MARK_BACK_DAYS} days only`);
  }

  /** Sets, changes or (with null) clears a meal mark. Members mark themselves; staff may mark on a member's behalf. */
  async markMeal(user: GymUser, memberId: string, date: string, slot: number, status: 'had' | 'skipped' | null) {
    this.checkMarkDate(date);
    await this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      if (status === null) {
        await tx.delete(mealLogs).where(and(eq(mealLogs.memberId, member.id), eq(mealLogs.onDate, date), eq(mealLogs.slot, slot)));
        return;
      }
      const [planned] = await tx.select({ id: mealPlanItems.id }).from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), eq(mealPlanItems.onDate, date), eq(mealPlanItems.slot, slot)));
      if (!planned) throw new BadRequestException('There is no meal planned for that slot');
      await tx
        .insert(mealLogs)
        .values({ tenantId: user.tenantId, memberId: member.id, onDate: date, slot, status, markedBy: user.id })
        .onConflictDoUpdate({ target: [mealLogs.memberId, mealLogs.onDate, mealLogs.slot], set: { status, markedBy: user.id, markedAt: new Date() } });
    });
  }

  /** A workout marked done is the member's attendance for that day (BRD). */
  async markWorkout(user: GymUser, memberId: string, date: string, status: 'done' | 'skipped' | null) {
    this.checkMarkDate(date);
    await this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      if (status === null) {
        await tx.delete(workoutLogs).where(and(eq(workoutLogs.memberId, member.id), eq(workoutLogs.onDate, date)));
        return;
      }
      const [planned] = await tx.select({ id: workoutPlans.id }).from(workoutPlans).where(and(eq(workoutPlans.memberId, member.id), eq(workoutPlans.onDate, date)));
      if (!planned) throw new BadRequestException('There is no workout planned for that day');
      await tx
        .insert(workoutLogs)
        .values({ tenantId: user.tenantId, memberId: member.id, onDate: date, status, markedBy: user.id })
        .onConflictDoUpdate({ target: [workoutLogs.memberId, workoutLogs.onDate], set: { status, markedBy: user.id, markedAt: new Date() } });
    });
  }

  /* ------------------------------------------------------------------ library and templates */

  listLibrary(user: GymUser) {
    return this.tdb.run(user, async (tx) => ({
      workouts: (await tx.select().from(workoutLibrary).where(eq(workoutLibrary.tenantId, user.tenantId)).orderBy(asc(workoutLibrary.name))).map(workoutOut),
      dietTemplates: (await tx.select().from(dietTemplates).where(eq(dietTemplates.tenantId, user.tenantId)).orderBy(asc(dietTemplates.name))).map((t) => ({ ...t, weeks: weeksOf(t) })),
    }));
  }
  createWorkout(user: GymUser, input: z.infer<typeof s.libraryWorkoutSchema>) {
    const exercises = input.exercises ?? (input.details ? detailsToExercises(input.details) : null);
    const details = input.details || (input.exercises ? exercisesToDetails(input.exercises) : '');
    return this.tdb.run(user, async (tx) =>
      workoutOut((await tx.insert(workoutLibrary).values({ tenantId: user.tenantId, name: input.name, details, goal: input.goal, minutes: input.minutes, exercises }).returning())[0]),
    );
  }
  deleteWorkout(user: GymUser, id: string) {
    return this.tdb.run(user, async (tx) => {
      const gone = await tx.delete(workoutLibrary).where(and(eq(workoutLibrary.tenantId, user.tenantId), eq(workoutLibrary.id, id))).returning({ id: workoutLibrary.id });
      if (!gone.length) throw new NotFoundException('Workout not found');
      // A deleted workout leaves its days in week templates empty (rest) instead of pointing at nothing.
      const weeks = await tx.select().from(workoutWeekTemplates).where(eq(workoutWeekTemplates.tenantId, user.tenantId));
      for (const w of weeks.filter((x) => x.days.includes(id))) {
        await tx.update(workoutWeekTemplates).set({ days: w.days.map((d) => (d === id ? null : d)), updatedAt: new Date() }).where(eq(workoutWeekTemplates.id, w.id));
      }
    });
  }
  updateWorkout(user: GymUser, id: string, changes: z.infer<typeof s.updateLibraryWorkoutSchema>) {
    const set: Partial<typeof workoutLibrary.$inferInsert> = { ...changes };
    // The exercise list and the free text are one thing written two ways: change one and the other follows.
    if (changes.exercises) set.details = changes.details ?? exercisesToDetails(changes.exercises);
    else if (changes.details !== undefined) set.exercises = detailsToExercises(changes.details);
    return this.tdb.run(user, async (tx) => {
      if (!Object.keys(set).length) throw new BadRequestException('Nothing to change');
      const [row] = await tx.update(workoutLibrary).set(set).where(and(eq(workoutLibrary.tenantId, user.tenantId), eq(workoutLibrary.id, id))).returning();
      if (!row) throw new NotFoundException('Workout not found');
      return workoutOut(row);
    });
  }

  updateDietTemplate(user: GymUser, id: string, changes: z.infer<typeof s.updateDietTemplateSchema>) {
    return this.tdb.run(user, async (tx) => {
      const [current] = await tx.select().from(dietTemplates).where(and(eq(dietTemplates.tenantId, user.tenantId), eq(dietTemplates.id, id)));
      if (!current) throw new NotFoundException('Diet template not found');
      const set: Partial<typeof dietTemplates.$inferInsert> = { ...changes };
      // The one-day editor of the mobile apps: its meals apply to every day of the week for its diet type.
      if (changes.meals || changes.dietType) set.weeks = weeksFromMeals(changes.dietType ?? current.dietType, changes.meals ?? current.meals);
      const [row] = await tx.update(dietTemplates).set(set).where(eq(dietTemplates.id, id)).returning();
      return { ...row, weeks: weeksOf(row) };
    });
  }

  /* ------------------------------------------------------------------ weekly diet templates */

  listDietPlans(user: GymUser) {
    return this.tdb.run(user, async (tx) =>
      (await tx.select().from(dietTemplates).where(eq(dietTemplates.tenantId, user.tenantId)).orderBy(asc(dietTemplates.name))).map(dietPlanOut),
    );
  }
  createDietPlan(user: GymUser, input: z.infer<typeof s.dietPlanSchema>) {
    const mirror = mirrorOf(input.weeks);
    return this.tdb.run(user, async (tx) =>
      dietPlanOut((await tx.insert(dietTemplates).values({ tenantId: user.tenantId, name: input.name, weeks: input.weeks, ...mirror }).returning())[0]),
    );
  }
  updateDietPlan(user: GymUser, id: string, changes: z.infer<typeof s.updateDietPlanSchema>) {
    return this.tdb.run(user, async (tx) => {
      const set: Partial<typeof dietTemplates.$inferInsert> = {};
      if (changes.name) set.name = changes.name;
      if (changes.weeks) Object.assign(set, { weeks: changes.weeks }, mirrorOf(changes.weeks));
      if (!Object.keys(set).length) throw new BadRequestException('Nothing to change');
      const [row] = await tx.update(dietTemplates).set(set).where(and(eq(dietTemplates.tenantId, user.tenantId), eq(dietTemplates.id, id))).returning();
      if (!row) throw new NotFoundException('Diet template not found');
      return dietPlanOut(row);
    });
  }

  /* ------------------------------------------------------------------ week templates for workouts */

  listWorkoutWeeks(user: GymUser) {
    return this.tdb.run(user, (tx) => tx.select().from(workoutWeekTemplates).where(eq(workoutWeekTemplates.tenantId, user.tenantId)).orderBy(asc(workoutWeekTemplates.name)).then((rows) => rows.map(weekOut)));
  }
  private async checkWeekDays(tx: Tx, user: GymUser, days: (string | null)[]) {
    const ids = [...new Set(days.filter((d): d is string => !!d))];
    if (!ids.length) return;
    const found = await tx.select({ id: workoutLibrary.id }).from(workoutLibrary).where(and(eq(workoutLibrary.tenantId, user.tenantId), inArray(workoutLibrary.id, ids)));
    if (found.length !== ids.length) throw new BadRequestException('One of the workouts is not in your library');
  }
  createWorkoutWeek(user: GymUser, input: z.infer<typeof s.workoutWeekSchema>) {
    return this.tdb.run(user, async (tx) => {
      await this.checkWeekDays(tx, user, input.days);
      return weekOut((await tx.insert(workoutWeekTemplates).values({ tenantId: user.tenantId, name: input.name, days: input.days }).returning())[0]);
    });
  }
  updateWorkoutWeek(user: GymUser, id: string, changes: z.infer<typeof s.updateWorkoutWeekSchema>) {
    return this.tdb.run(user, async (tx) => {
      if (!Object.keys(changes).length) throw new BadRequestException('Nothing to change');
      if (changes.days) await this.checkWeekDays(tx, user, changes.days);
      const [row] = await tx.update(workoutWeekTemplates).set({ ...changes, updatedAt: new Date() }).where(and(eq(workoutWeekTemplates.tenantId, user.tenantId), eq(workoutWeekTemplates.id, id))).returning();
      if (!row) throw new NotFoundException('Week template not found');
      return weekOut(row);
    });
  }
  deleteWorkoutWeek(user: GymUser, id: string) {
    return this.tdb.run(user, async (tx) => {
      const gone = await tx.delete(workoutWeekTemplates).where(and(eq(workoutWeekTemplates.tenantId, user.tenantId), eq(workoutWeekTemplates.id, id))).returning({ id: workoutWeekTemplates.id });
      if (!gone.length) throw new NotFoundException('Week template not found');
    });
  }

  /** Reminders the gym's staff sent this member, newest first. */
  async ownReminders(user: GymUser) {
    return this.tdb.run(user, (tx) =>
      tx.select({ id: reminders.id, message: reminders.message, sentAt: reminders.sentAt }).from(reminders).where(and(eq(reminders.tenantId, user.tenantId), eq(reminders.memberId, user.profileId ?? ''))).orderBy(desc(reminders.sentAt)).limit(20),
    );
  }

  createDietTemplate(user: GymUser, input: z.infer<typeof s.dietTemplateSchema>) {
    return this.tdb.run(user, async (tx) => {
      const row = (await tx.insert(dietTemplates).values({ ...input, weeks: weeksFromMeals(input.dietType, input.meals), tenantId: user.tenantId }).returning())[0];
      return { ...row, weeks: weeksOf(row) };
    });
  }
  deleteDietTemplate(user: GymUser, id: string) {
    return this.tdb.run(user, async (tx) => {
      const gone = await tx.delete(dietTemplates).where(and(eq(dietTemplates.tenantId, user.tenantId), eq(dietTemplates.id, id))).returning({ id: dietTemplates.id });
      if (!gone.length) throw new NotFoundException('Template not found');
    });
  }

  /* ------------------------------------------------------------------ performance */

  /** Counts per active client over the last `days` days (today included), in four grouped queries. */
  private async statsFor(tx: Tx, user: GymUser, days: number) {
    const clients = await tx
      .select()
      .from(members)
      .where(and(eq(members.tenantId, user.tenantId), eq(members.status, 'active'), memberScope(user)));
    return this.statsForClients(tx, clients, days);
  }

  /**
   * The same figures for any list of members. The extra block adds what the console rows need beyond the
   * four counts: the weigh-ins in the window, the first and latest weight, and how many of the next 3 days have a plan.
   */
  async statsForClients(tx: Tx, clients: (typeof members.$inferSelect)[], days: number) {
    const now = today();
    const from = addDays(now, -(days - 1));
    const ids = clients.map((c) => c.id);
    const empty = new Map<string, ClientStats>();
    if (!ids.length) return { clients, stats: empty, from, now };

    // One statement for all six figures. The database is a network hop away, so six separate reads
    // (which a single connection runs one after another) cost six round trips; this costs one.
    const idList = sql.join(ids.map((id) => sql`${id}::uuid`), sql`, `);
    const figures = await tx.execute<{ member_id: string; wp: number; wd: number; mp: number; mh: number; last_w: string | null; last_m: string | null }>(sql`
      select m.id as member_id,
        (select count(*)::int from fitcheq.workout_plans x where x.member_id = m.id and x.on_date between ${from} and ${now}) as wp,
        (select count(*)::int from fitcheq.workout_logs x where x.member_id = m.id and x.status = 'done' and x.on_date between ${from} and ${now}) as wd,
        (select count(*)::int from fitcheq.meal_plan_items x where x.member_id = m.id and x.on_date between ${from} and ${now}) as mp,
        (select count(*)::int from fitcheq.meal_logs x where x.member_id = m.id and x.status = 'had' and x.on_date between ${from} and ${now}) as mh,
        (select max(x.on_date)::text from fitcheq.workout_logs x where x.member_id = m.id and x.status = 'done') as last_w,
        (select max(x.on_date)::text from fitcheq.meal_logs x where x.member_id = m.id and x.status = 'had') as last_m
      from fitcheq.members m where m.id in (${idList})`);
    const wpM = new Map<string, number>(), wdM = new Map<string, number>(), mpM = new Map<string, number>(), mhM = new Map<string, number>();
    const lastWM = new Map<string, string | null>(), lastMM = new Map<string, string | null>();
    for (const r of figures.rows) {
      wpM.set(r.member_id, r.wp); wdM.set(r.member_id, r.wd); mpM.set(r.member_id, r.mp); mhM.set(r.member_id, r.mh);
      lastWM.set(r.member_id, r.last_w); lastMM.set(r.member_id, r.last_m);
    }
    const stats = new Map<string, ClientStats>();
    for (const c of clients) {
      const lw = lastWM.get(c.id) ?? null;
      const lm = lastMM.get(c.id) ?? null;
      stats.set(c.id, {
        joinedOn: c.joinedOn,
        workoutsPlanned: wpM.get(c.id) ?? 0, workoutsDone: wdM.get(c.id) ?? 0,
        mealsPlanned: mpM.get(c.id) ?? 0, mealsHad: mhM.get(c.id) ?? 0,
        lastWorkoutDone: lw, lastSeen: [lw, lm].filter((x): x is string => !!x).sort((a, b) => a.localeCompare(b)).pop() ?? null,
      });
    }
    return { clients, stats, from, now };
  }

  /** Per-member extras for the console: weights in the window, first and latest weight, plans in the next 3 days. */
  async extrasFor(tx: Tx, ids: string[], days: number) {
    const now = today();
    const from = addDays(now, -(days - 1));
    const out = new Map<string, { nextPlanned: number; windowFirst: number | null; windowLast: number | null; windowCount: number; first: number | null; last: number | null }>();
    if (!ids.length) return out;
    const idList = sql.join(ids.map((id) => sql`${id}::uuid`), sql`, `);
    const res = await tx.execute<{ id: string; next_planned: number; wf: number | null; wl: number | null; wn: number; w_first: number | null; w_last: number | null }>(sql`
      select m.id,
        (select count(distinct u.d)::int from (
           select x.on_date as d from fitcheq.meal_plan_items x where x.member_id = m.id and x.on_date between ${now} and ${addDays(now, 2)}
           union select y.on_date from fitcheq.workout_plans y where y.member_id = m.id and y.on_date between ${now} and ${addDays(now, 2)}) u) as next_planned,
        (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id and w.on_date between ${from} and ${now} order by w.on_date asc limit 1) as wf,
        (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id and w.on_date between ${from} and ${now} order by w.on_date desc limit 1) as wl,
        (select count(*)::int from fitcheq.weight_entries w where w.member_id = m.id and w.on_date between ${from} and ${now}) as wn,
        (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id order by w.on_date asc limit 1) as w_first,
        (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id order by w.on_date desc limit 1) as w_last
      from fitcheq.members m where m.id in (${idList})`);
    for (const r of res.rows) {
      out.set(r.id, { nextPlanned: r.next_planned, windowFirst: r.wf, windowLast: r.wl, windowCount: r.wn, first: r.w_first, last: r.w_last });
    }
    return out;
  }

  async clientPerformance(user: GymUser, q: z.infer<typeof s.clientsQuerySchema>) {
    return this.tdb.run(user, async (tx) => {
      const { clients, stats, now } = await this.statsFor(tx, user, q.days);
      const trainers = await tx.select({ id: staff.id, name: staff.name }).from(staff).where(eq(staff.tenantId, user.tenantId));
      const extras = await this.extrasFor(tx, clients.map((c) => c.id), q.days);
      const rows = clients
        .filter((c) => (!q.trainerId || c.trainerId === q.trainerId) && (!q.unassigned || !c.trainerId))
        .map((c) => {
          const st = stats.get(c.id)!;
          const ex = extras.get(c.id);
          const status = clientStatus(st, now);
          const currentKg = ex?.last != null ? ex.last / 1000 : null;
          const startKg = c.startWeightKg ?? (ex?.first != null ? ex.first / 1000 : null);
          const target = targetProgress(startKg, currentKg, c.targetWeightKg);
          const nextPlanned = ex?.nextPlanned ?? 0;
          return {
            id: c.id, name: c.name, phone: c.phone, trainerId: c.trainerId,
            trainerName: trainers.find((t) => t.id === c.trainerId)?.name ?? null,
            status, daysAway: daysAway(st, now),
            workoutPercent: percent(st.workoutsDone, st.workoutsPlanned), mealPercent: percent(st.mealsHad, st.mealsPlanned),
            lastSeen: st.lastSeen, fee: feeState(c.paidUntil, now),
            /** What the console shows: 'away' counts as 'Needs attention'. */
            coachingLabel: COACHING_LABELS[status],
            goal: c.goal,
            membership: membership(c.paidUntil, now),
            workoutsDone: st.workoutsDone, workoutsPlanned: st.workoutsPlanned,
            lastWorkoutOn: st.lastWorkoutDone,
            lastWorkoutDaysAgo: st.lastWorkoutDone ? daysBetween(st.lastWorkoutDone, now) : null,
            currentWeightKg: currentKg,
            /** Latest minus earliest weigh-in inside the window; null with fewer than two weigh-ins. */
            weightChangeKg: ex && ex.windowCount >= 2 && ex.windowFirst != null && ex.windowLast != null ? Math.round(((ex.windowLast - ex.windowFirst) / 1000) * 10) / 10 : null,
            target: target ? { percent: target.percent, remainingKg: target.remainingKg } : null,
            /** Days with a meal or workout plan among today and the next two. */
            nextDays: { planned: nextPlanned, of: 3, label: nextPlanned >= 3 ? 'Planned' : `${nextPlanned} of 3` },
          };
        })
        .sort((a, b) => URGENCY[a.status] - URGENCY[b.status] || b.daysAway - a.daysAway || a.name.localeCompare(b.name));
      const counts: Record<ClientStatus, number> = { on_track: 0, needs_attention: 0, at_risk: 0, away: 0, getting_started: 0 };
      for (const r of rows) counts[r.status]++;
      const labelCounts = { 'On track': counts.on_track, 'Needs attention': counts.needs_attention + counts.away, 'At risk': counts.at_risk, 'Getting started': counts.getting_started };
      const plannedW = rows.length ? [...stats.values()].reduce((n, x) => n + x.workoutsPlanned, 0) : 0;
      const doneW = rows.length ? [...stats.values()].reduce((n, x) => n + x.workoutsDone, 0) : 0;
      const average = (values: (number | null)[]) => {
        const known = values.filter((v): v is number => v !== null);
        return known.length ? Math.round(known.reduce((a, b) => a + b, 0) / known.length) : null;
      };
      return {
        days: q.days, counts, labelCounts, total: rows.length, workoutPercent: percent(doneW, plannedW),
        /** The 'Adherence' card: the average of each client's own rate, over clients that have one. */
        adherence: { workoutsDone: average(rows.map((r) => r.workoutPercent)), mealsHad: average(rows.map((r) => r.mealPercent)) },
        clients: rows,
      };
    });
  }

  /** Each trainer's follow-up score with its four components, computed on demand from the live marks. */
  async trainerPerformance(user: GymUser, q: z.infer<typeof s.periodSchema>) {
    return this.tdb.run(user, async (tx) => {
      const now = today();
      const allStaff = await tx.select().from(staff).where(and(eq(staff.tenantId, user.tenantId), eq(staff.role, 'trainer'), eq(staff.active, true)));
      // A trainer sees only their own score; owners and admins see everyone's.
      const trainers = user.role === 'trainer' ? allStaff.filter((t) => t.id === user.profileId) : allStaff;
      const owner = { ...user, role: 'owner' as const };
      const { clients, stats } = await this.statsFor(tx, owner, q.days);
      const ids = clients.map((c) => c.id);
      const windowEnd = addDays(now, 2);
      const planned = ids.length
        ? await tx
            .select({ memberId: mealPlanItems.memberId, days: sql<number>`count(distinct ${mealPlanItems.onDate})::int` })
            .from(mealPlanItems)
            .where(and(inArray(mealPlanItems.memberId, ids), gte(mealPlanItems.onDate, now), lte(mealPlanItems.onDate, windowEnd)))
            .groupBy(mealPlanItems.memberId)
        : [];
      const reminded = ids.length
        ? await tx
            .selectDistinct({ memberId: reminders.memberId })
            .from(reminders)
            .where(and(inArray(reminders.memberId, ids), gte(reminders.sentAt, new Date(Date.now() - RULES.remindedWithinDays * 86_400_000)), or(isNull(reminders.topic), ne(reminders.topic, 'payment'))))
        : [];
      const remindedSet = new Set(reminded.map((r) => r.memberId));

      // Extra figures for the trainer cards, in one statement: reminders sent, how far ahead plans run,
      // and each client's first and latest weight (for progress towards their target).
      const extra = new Map<string, { rem: number; lastPlan: string | null; lastPlannedAt: Date | null; first: number | null; last: number | null }>();
      if (ids.length) {
        const idList = sql.join(ids.map((id) => sql`${id}::uuid`), sql`, `);
        const since = new Date(Date.now() - q.days * 86_400_000);
        const res = await tx.execute<{ id: string; rem: number; last_plan: string | null; planned_at: Date | null; w_first: number | null; w_last: number | null }>(sql`
          select m.id,
            (select count(*)::int from fitcheq.reminders r where r.member_id = m.id and r.sent_at >= ${since} and coalesce(r.topic, '') <> 'payment') as rem,
            (select max(x.on_date)::text from fitcheq.meal_plan_items x where x.member_id = m.id) as last_plan,
            (select greatest(
               (select max(x.planned_at) from fitcheq.meal_plan_items x where x.member_id = m.id),
               (select max(y.planned_at) from fitcheq.workout_plans y where y.member_id = m.id))) as planned_at,
            (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id order by w.on_date asc limit 1) as w_first,
            (select w.weight_grams from fitcheq.weight_entries w where w.member_id = m.id order by w.on_date desc limit 1) as w_last
          from fitcheq.members m where m.id in (${idList})`);
        for (const r of res.rows) extra.set(r.id, { rem: r.rem, lastPlan: r.last_plan, lastPlannedAt: r.planned_at ? new Date(r.planned_at) : null, first: r.w_first, last: r.w_last });
      }
      /** Share of the way from the first weight to the target, 0 to 100; null when there is no target or no weigh-ins. */
      const progressOf = (c: (typeof clients)[number]) => {
        const e = extra.get(c.id);
        if (!e || e.last === null) return null;
        return targetProgress(c.startWeightKg ?? (e.first != null ? e.first / 1000 : null), e.last / 1000, c.targetWeightKg)?.percent ?? null;
      };

      const rows = trainers.map((t) => {
        const mine = clients.filter((c) => c.trainerId === t.id);
        const mineStats = mine.map((c) => stats.get(c.id)!);
        const away = mine.filter((c) => daysAway(stats.get(c.id)!, now) >= RULES.awayDays);
        const result = trainerScore({
          clients: mine.length,
          clientsPlanned3Days: mine.filter((c) => (planned.find((p) => p.memberId === c.id)?.days ?? 0) >= 3).length,
          awayClients: away.length,
          awayClientsReminded: away.filter((c) => remindedSet.has(c.id)).length,
          workoutsPlanned: mineStats.reduce((n, x) => n + x.workoutsPlanned, 0),
          workoutsDone: mineStats.reduce((n, x) => n + x.workoutsDone, 0),
          mealsPlanned: mineStats.reduce((n, x) => n + x.mealsPlanned, 0),
          mealsHad: mineStats.reduce((n, x) => n + x.mealsHad, 0),
        });
        const progress = mine.map(progressOf).filter((p): p is number => p !== null);
        const statuses = mine.map((c) => clientStatus(stats.get(c.id)!, now));
        const lastPlan = mine.map((c) => extra.get(c.id)?.lastPlan ?? null).filter((d): d is string => !!d).sort().pop() ?? null;
        const lastPlannedAt = mine.map((c) => extra.get(c.id)?.lastPlannedAt ?? null).filter((d): d is Date => !!d).sort((a, b) => a.getTime() - b.getTime()).pop() ?? null;
        return {
          id: t.id, name: t.name, clients: mine.length, awayClients: away.length, ...result,
          awayClientsReminded: away.filter((c) => remindedSet.has(c.id)).length,
          remindersSent: mine.reduce((n, c) => n + (extra.get(c.id)?.rem ?? 0), 0),
          /** The last day any of this trainer's clients has a meal plan for; shows how far ahead they plan. */
          plannedThrough: lastPlan,
          /** When a plan for any of this trainer's clients was last written; null if none has been. */
          lastPlannedAt: lastPlannedAt?.toISOString() ?? null,
          lastPlannedDaysAgo: lastPlannedAt ? Math.max(0, daysBetween(today(lastPlannedAt), now)) : null,
          avgProgressPercent: progress.length ? Math.round(progress.reduce((a, b) => a + b, 0) / progress.length) : null,
          onTrack: statuses.filter((x) => x === 'on_track').length,
          atRisk: statuses.filter((x) => x === 'at_risk').length,
        };
      });
      const knownIds = new Set(allStaff.map((t) => t.id));
      const unassigned = user.role === 'trainer' ? 0 : clients.filter((c) => !c.trainerId || !knownIds.has(c.trainerId)).length;
      return { days: q.days, unassignedMembers: unassigned, scoreWeights: RULES.scoreWeights, trainers: rows.sort((a, b) => (b.score ?? -1) - (a.score ?? -1) || a.name.localeCompare(b.name)) };
    });
  }

  /** The trainer's home screen: who came today, who is away, whose plan is missing, and their own score. */
  async trainerToday(user: GymUser) {
    const performance = await this.clientPerformance(user, { days: 7 });
    return this.tdb.run(user, async (tx) => {
      const now = today();
      const ids = performance.clients.map((c) => c.id);
      const came = ids.length
        ? await tx.select({ memberId: workoutLogs.memberId }).from(workoutLogs).where(and(inArray(workoutLogs.memberId, ids), eq(workoutLogs.onDate, now), eq(workoutLogs.status, 'done')))
        : [];
      const tomorrow = ids.length
        ? await tx.selectDistinct({ memberId: mealPlanItems.memberId }).from(mealPlanItems).where(and(inArray(mealPlanItems.memberId, ids), gte(mealPlanItems.onDate, addDays(now, 1)), lte(mealPlanItems.onDate, addDays(now, 3))))
        : [];
      const cameSet = new Set(came.map((c) => c.memberId));
      const plannedSet = new Set(tomorrow.map((c) => c.memberId));
      return {
        counts: performance.counts,
        came: performance.clients.filter((c) => cameSet.has(c.id)),
        away: performance.clients.filter((c) => c.daysAway >= RULES.awayDays),
        missingPlans: performance.clients.filter((c) => !plannedSet.has(c.id)),
      };
    });
  }

  async remind(user: GymUser, memberId: string, message: string, topic: 'workouts' | 'payment' | 'general' = 'workouts') {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      const [row] = await tx.insert(reminders).values({ tenantId: user.tenantId, memberId: member.id, sentBy: user.id, message, topic }).returning();
      return row;
    });
  }

  /** The member's own home screen: today's meals and workout with marks, plus the last 7 days' adherence. */
  async memberToday(user: GymUser) {
    const now = today();
    const plan = await this.plan(user, user.profileId!, { from: addDays(now, -6), to: now });
    const week = plan.days;
    const meals = week.flatMap((d) => d.meals);
    const workouts = week.flatMap((d) => (d.workout ? [d.workout] : []));
    return {
      date: now,
      today: week[week.length - 1],
      week: {
        workoutsPlanned: workouts.length, workoutsDone: workouts.filter((w) => w.status === 'done').length,
        mealsPlanned: meals.length, mealsHad: meals.filter((m) => m.status === 'had').length,
      },
      days: week.map((d) => ({ date: d.date, workoutDone: d.workout?.status === 'done' })),
    };
  }

  /* ------------------------------------------------------------------ owner overview */

  async overview(user: GymUser) {
    const now = today();
    const [performance, months] = await Promise.all([
      this.clientPerformance(user, { days: 7 }),
      this.tdb.run(user, (tx) =>
        tx
          .select({ month: sql<string>`to_char(${memberPayments.paidOn}, 'YYYY-MM')`, total: sql<number>`sum(${memberPayments.amountPaise})::float8` })
          .from(memberPayments)
          .where(and(eq(memberPayments.tenantId, user.tenantId), gte(memberPayments.paidOn, addDays(now, -180))))
          .groupBy(sql`1`)
          .orderBy(sql`1`),
      ),
    ]);
    {
      const fees = { paid: 0, due_soon: 0, overdue: 0 };
      for (const c of performance.clients) fees[c.fee]++;
      return {
        activeMembers: performance.total,
        statusCounts: performance.counts,
        fees,
        collectedByMonth: months.map((m) => ({ month: m.month, totalPaise: m.total })),
        atRisk: performance.clients.filter((c) => c.status === 'at_risk').slice(0, 10),
      };
    }
  }
}
