import { Injectable } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, asc, eq, gte, isNull, sql } from 'drizzle-orm';
import { z } from 'zod';
import { addDays, today } from '../common/dates';
import type { Database } from '../db/database';
import { mealLogs, mealPlanItems, members, staff, tenants, weightEntries, workoutLogs, workoutPlans } from '../db/schema';
import { body, daysApart, membership, monthLabel, RULES, streaks, targetProgress } from './coaching.logic';
import { CoachingService } from './coaching.service';
import type { GymUser } from './gym-auth';
import * as s from './gym.schemas';
import { MEAL_SLOTS } from './library.logic';
import { memberScope, requireMember } from './people.service';
import { TenantDb } from './tenant-db';

const dietLabel = (d: string) => (d === 'veg' ? 'Veg' : 'Non-veg');
const firstName = (name: string) => name.trim().split(/\s+/)[0] ?? name;

/** The owner console's read-only pages: the Business dashboard, the Members directory and one member's progress. */
@Injectable()
export class BusinessService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly tdb: TenantDb,
    private readonly coaching: CoachingService,
  ) {}

  /* ------------------------------------------------------------------ Members page */

  async directory(user: GymUser, q: z.infer<typeof s.directoryQuerySchema>) {
    const now = today();
    return this.tdb.run(user, async (tx) => {
      const rows = await tx
        .select({ member: members, trainerName: staff.name })
        .from(members)
        .leftJoin(staff, eq(staff.id, members.trainerId))
        .where(and(eq(members.tenantId, user.tenantId), eq(members.status, q.status), memberScope(user)))
        .orderBy(asc(members.name))
        .limit(1000);
      const clients = rows.map((r) => r.member);
      const { stats } = await this.coaching.statsForClients(tx, clients, q.days);
      const extras = await this.coaching.extrasFor(tx, clients.map((c) => c.id), q.days);
      const all = rows.map(({ member: m, trainerName }) => {
        const st = stats.get(m.id);
        const ex = extras.get(m.id);
        const current = ex?.last != null ? ex.last / 1000 : null;
        const planned = st?.mealsPlanned ?? 0;
        return {
          id: m.id, memberNo: m.memberNo, name: m.name, phone: m.phone, status: m.status,
          trainerId: m.trainerId, trainerName,
          dietType: m.dietType, dietLabel: dietLabel(m.dietType), goal: m.goal,
          membership: membership(m.paidUntil, now),
          activity: {
            days: q.days,
            lastWorkoutOn: st?.lastWorkoutDone ?? null,
            lastWorkoutDaysAgo: st?.lastWorkoutDone ? daysApart(st.lastWorkoutDone, now) : null,
            workoutsDone: st?.workoutsDone ?? 0, workoutsPlanned: st?.workoutsPlanned ?? 0,
            mealPercent: planned ? Math.round(((st?.mealsHad ?? 0) / planned) * 100) : null,
          },
          weights: { currentKg: current, idealKg: body(m.heightCm, current, m.idealWeightKg).idealWeightKg, targetKg: m.targetWeightKg },
        };
      });
      const count = (status: string) => all.filter((m) => m.membership.status === status).length;
      const term = (q.q ?? '').trim().toLowerCase();
      const digits = term.replace(/\D/g, '');
      const phoneSearch = /^[+\d\s()-]+$/.test(term) && digits.length > 0;
      const visible = all.filter(
        (m) =>
          (!q.membership || m.membership.status === q.membership) &&
          (!q.trainerId || m.trainerId === q.trainerId) &&
          (!q.unassigned || !m.trainerId) &&
          (!term || m.name.toLowerCase().includes(term) || (phoneSearch && m.phone.replace(/\D/g, '').includes(digits))),
      );
      return {
        days: q.days,
        counts: { all: all.length, paid: count('paid'), overdue: count('overdue'), due_soon: count('due_soon'), not_set: count('not_set') },
        shown: visible.length,
        members: visible,
      };
    });
  }

  /* ------------------------------------------------------------------ Member workspace: Progress tab */

  async progress(user: GymUser, memberId: string, query: z.infer<typeof s.progressQuerySchema>) {
    const now = today();
    const month = query.month ?? now.slice(0, 7);
    const monthStart = `${month}-01`;
    const nextMonth = new Date(Date.UTC(Number(month.slice(0, 4)), Number(month.slice(5, 7)), 1)).toISOString().slice(0, 10);
    const monthEnd = addDays(nextMonth, -1);
    const upTo = monthEnd < now ? monthEnd : now; // plans after today are not "missed" yet
    const windowFrom = addDays(now, -13);
    const streakFrom = addDays(now, -120);
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, memberId);
      const [weights, doneRows, planRows, mealPlans, mealMarks] = await Promise.all([
        tx.select().from(weightEntries).where(eq(weightEntries.memberId, member.id)).orderBy(asc(weightEntries.onDate)).limit(1000),
        tx.select({ d: workoutLogs.onDate }).from(workoutLogs).where(and(eq(workoutLogs.memberId, member.id), eq(workoutLogs.status, 'done'), gte(workoutLogs.onDate, streakFrom))),
        tx.select({ d: workoutPlans.onDate }).from(workoutPlans).where(and(eq(workoutPlans.memberId, member.id), gte(workoutPlans.onDate, streakFrom))),
        tx.select({ d: mealPlanItems.onDate, slot: mealPlanItems.slot }).from(mealPlanItems).where(and(eq(mealPlanItems.memberId, member.id), gte(mealPlanItems.onDate, streakFrom))),
        tx.select({ d: mealLogs.onDate, slot: mealLogs.slot, status: mealLogs.status }).from(mealLogs).where(and(eq(mealLogs.memberId, member.id), gte(mealLogs.onDate, streakFrom))),
      ]);
      const [lastDone] = await tx.select({ d: sql<string | null>`max(${workoutLogs.onDate})::text` }).from(workoutLogs).where(and(eq(workoutLogs.memberId, member.id), eq(workoutLogs.status, 'done')));
      const done = new Set(doneRows.map((r) => r.d));
      const had = new Set(mealMarks.filter((m) => m.status === 'had').map((m) => `${m.d}:${m.slot}`));
      const inRange = (d: string, from: string, to: string) => d >= from && d <= to;

      // The 14-day consistency card.
      const w14Planned = planRows.filter((r) => inRange(r.d, windowFrom, now)).length;
      const w14Done = [...done].filter((d) => inRange(d, windowFrom, now)).length;
      const m14 = mealPlans.filter((m) => inRange(m.d, windowFrom, now));
      const m14Had = m14.filter((m) => had.has(`${m.d}:${m.slot}`)).length;
      const run = streaks(done, streakFrom, now);

      // The month card.
      const monthPlans = planRows.filter((r) => inRange(r.d, monthStart, upTo));
      const monthDone = [...done].filter((d) => inRange(d, monthStart, upTo));
      const monthMeals = mealPlans.filter((m) => inRange(m.d, monthStart, upTo));
      const monthHad = monthMeals.filter((m) => had.has(`${m.d}:${m.slot}`));
      const skipped = new Map<number, number>();
      for (const m of monthMeals) {
        if (had.has(`${m.d}:${m.slot}`)) continue;
        const explicit = mealMarks.some((l) => l.d === m.d && l.slot === m.slot && l.status === 'skipped');
        if (explicit || m.d < now) skipped.set(m.slot, (skipped.get(m.slot) ?? 0) + 1);
      }
      const monthStreaks = streaks(new Set(monthDone), monthStart, upTo);

      // Weight and target.
      const current = weights.length ? weights[weights.length - 1].weightGrams / 1000 : null;
      const start = member.startWeightKg ?? (weights.length ? weights[0].weightGrams / 1000 : null);
      const figures = body(member.heightCm, current, member.idealWeightKg);
      return {
        memberId: member.id,
        consistency: {
          days: 14,
          workoutsDone: w14Done, workoutsPlanned: w14Planned,
          mealPercent: m14.length ? Math.round((m14Had / m14.length) * 100) : null,
          currentStreak: run.current,
          lastWorkoutOn: lastDone?.d ?? null,
          lastWorkoutDaysAgo: lastDone?.d ? daysApart(lastDone.d, now) : null,
        },
        month: {
          month,
          label: new Date(`${monthStart}T00:00:00Z`).toLocaleDateString('en-GB', { month: 'long', year: 'numeric', timeZone: 'UTC' }),
          workoutsDone: monthDone.length, workoutsPlanned: monthPlans.length,
          mealsHad: monthHad.length, mealsPlanned: monthMeals.length,
          mealPercent: monthMeals.length ? Math.round((monthHad.length / monthMeals.length) * 100) : null,
          bestStreak: monthStreaks.best,
          /** Planned workouts up to today that were not done. */
          daysMissed: Math.max(0, monthPlans.length - monthPlans.filter((p) => done.has(p.d)).length),
          skippedMeals: [...skipped.entries()]
            .map(([slot, count]) => ({ slot, label: MEAL_SLOTS.find((x) => x.slot === slot)?.label ?? `Meal ${slot}`, count }))
            .sort((a, b) => b.count - a.count || a.slot - b.slot)
            .slice(0, 3),
        },
        body: {
          heightCm: member.heightCm,
          currentKg: current, startKg: start, idealKg: figures.idealWeightKg, targetKg: member.targetWeightKg,
          bmi: figures.bmi, healthyRangeKg: figures.healthyRangeKg,
          progress: targetProgress(start, current, member.targetWeightKg),
        },
        weights: weights.map((w) => ({ onDate: w.onDate, weightKg: w.weightGrams / 1000 })),
      };
    });
  }

  /* ------------------------------------------------------------------ Business page */

  async business(user: GymUser) {
    const now = today();
    const monthStart = `${now.slice(0, 7)}-01`;
    const months: string[] = [];
    {
      let y = Number(now.slice(0, 4));
      let m = Number(now.slice(5, 7));
      for (let i = 0; i < 6; i++) {
        months.unshift(`${y}-${String(m).padStart(2, '0')}`);
        m--;
        if (m === 0) { m = 12; y--; }
      }
    }
    const [performance, trainers, tenant, money] = await Promise.all([
      this.coaching.clientPerformance(user, { days: 14 }),
      this.coaching.trainerPerformance(user, { days: 14 }),
      this.db.select({ name: tenants.name }).from(tenants).where(eq(tenants.id, user.tenantId)),
      this.tdb.run(user, async (tx) => {
        const collected = await tx.execute<{ month: string; total: string }>(sql`
          select to_char(paid_on, 'YYYY-MM') as month, sum(amount_paise)::text as total
          from fitcheq.member_payments where tenant_id = ${user.tenantId}::uuid and paid_on >= ${`${months[0]}-01`}
          group by 1`);
        const due = await tx.execute<{ id: string; name: string; paid_until: string; custom: string | null; plan_name: string | null; plan_price: string | null; last_paid: string | null; trainer: string | null }>(sql`
          select m.id, m.name, m.paid_until::text as paid_until, m.custom_fee_paise::text as custom, fp.name as plan_name, fp.price_paise::text as plan_price,
            (select p.amount_paise::text from fitcheq.member_payments p where p.member_id = m.id order by p.paid_on desc, p.created_at desc limit 1) as last_paid,
            t.name as trainer
          from fitcheq.members m
          left join fitcheq.fee_plans fp on fp.id = m.fee_plan_id
          left join fitcheq.staff t on t.id = m.trainer_id
          where m.tenant_id = ${user.tenantId}::uuid and m.status = 'active' and m.paid_until is not null and m.paid_until <= ${addDays(now, RULES.feeDueSoonDays)}
          order by m.paid_until asc, m.name asc`);
        const notSet = await tx.select({ n: sql<number>`count(*)::int` }).from(members).where(and(eq(members.tenantId, user.tenantId), eq(members.status, 'active'), isNull(members.paidUntil)));
        const fresh = await tx.select({ n: sql<number>`count(*)::int` }).from(members).where(and(eq(members.tenantId, user.tenantId), eq(members.status, 'active'), gte(members.joinedOn, monthStart)));
        const recent = await tx.execute<{ member_id: string; topic: string | null }>(sql`
          select distinct member_id, topic from fitcheq.reminders
          where tenant_id = ${user.tenantId}::uuid and sent_at >= ${new Date(Date.now() - RULES.remindedWithinDays * 86_400_000)}`);
        return { collected: collected.rows, due: due.rows, notSet: notSet[0].n, newThisMonth: fresh[0].n, recent: recent.rows };
      }),
    ]);

    // Fees collected: six calendar months ending this month, zero where nothing was received.
    const totals = new Map(money.collected.map((r) => [r.month, Number(r.total)]));
    const collections = months.map((month, i) => {
      const totalPaise = totals.get(month) ?? 0;
      const previous = i > 0 ? (totals.get(months[i - 1]) ?? 0) : null;
      const changePaise = previous === null ? null : totalPaise - previous;
      return {
        month, label: monthLabel(month), year: Number(month.slice(0, 4)), totalPaise,
        previousMonthPaise: previous, changePaise,
        /** Whole percent against the previous month; null when there is no previous month or it collected nothing. */
        changePercent: previous && changePaise !== null ? Math.round((changePaise / previous) * 100) : null,
      };
    });
    const thisMonth = collections[5];

    const reminded = (id: string, payment: boolean) => money.recent.some((r) => r.member_id === id && (payment ? r.topic === 'payment' : r.topic !== 'payment'));
    const payments = money.due.map((r) => {
      const daysToDue = daysApart(now, r.paid_until);
      const amountPaise = Number(r.custom ?? r.plan_price ?? r.last_paid ?? 0) || null;
      return {
        memberId: r.id, name: r.name, trainerName: r.trainer,
        planName: r.plan_name ?? (r.custom ? 'Custom' : 'Membership'),
        amountPaise, paidUntil: r.paid_until, daysToDue,
        state: daysToDue < 0 ? ('overdue' as const) : daysToDue === 0 ? ('due_today' as const) : ('due_soon' as const),
        label: daysToDue < 0 ? `Overdue ${-daysToDue}d` : daysToDue === 0 ? 'Due today' : `Due in ${daysToDue}d`,
        reminded: reminded(r.id, true),
        suggestedMessage: `Hi ${firstName(r.name)}, a quick reminder to review your gym membership payment.`,
      };
    });
    const overdue = payments.filter((p) => p.daysToDue < 0);
    const renewals = payments.filter((p) => p.daysToDue >= 0);
    const sum = (list: typeof payments) => list.reduce((n, p) => n + (p.amountPaise ?? 0), 0);

    const atRiskAll = performance.clients.filter((c) => c.status === 'at_risk');
    return {
      asOf: now,
      gym: { name: tenant[0]?.name ?? '' },
      kpis: {
        feesCollected: { month: thisMonth.month, label: thisMonth.label, totalPaise: thisMonth.totalPaise, previousMonthPaise: thisMonth.previousMonthPaise, changePaise: thisMonth.changePaise, changePercent: thisMonth.changePercent },
        overdue: { totalPaise: sum(overdue), members: overdue.length },
        renewals: { windowDays: RULES.feeDueSoonDays, totalPaise: sum(renewals), members: renewals.length },
        activeMembers: { total: performance.total, newThisMonth: money.newThisMonth, atRisk: atRiskAll.length },
      },
      collections: {
        months: collections,
        /** The 3-month view is the last three entries; totals and averages over a range are the UI's sum of `totalPaise`. */
        rangeOptions: [3, 6],
      },
      trainers: trainers.trainers.map((t) => ({
        id: t.id, name: t.name, clients: t.clients, score: t.score,
        workoutPercent: t.components.workoutsDone, awayClients: t.awayClients, awayClientsReminded: t.awayClientsReminded,
      })),
      atRisk: {
        total: atRiskAll.length,
        members: atRiskAll.slice(0, 10).map((c) => ({
          memberId: c.id, name: c.name, trainerName: c.trainerName,
          daysSinceWorkout: c.daysAway, lastWorkoutOn: c.lastWorkoutOn,
          reminded: reminded(c.id, false),
          suggestedMessage: `Hi ${firstName(c.name)}, a quick reminder to check your workout plan for the week.`,
        })),
      },
      paymentsToCollect: { total: payments.length, notSetMembers: money.notSet, items: payments },
    };
  }
}
