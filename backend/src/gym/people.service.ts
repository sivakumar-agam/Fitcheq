import { BadRequestException, ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { and, asc, desc, eq, ilike, isNull, or, sql } from 'drizzle-orm';
import { createHash, randomBytes } from 'node:crypto';
import { z } from 'zod';
import { addDays, addMonths, today } from '../common/dates';
import { isUniqueViolation } from '../db/database';
import {
  branches, feePlans, memberCounters, memberPayments, members, staff, userAssignments, weightEntries,
} from '../db/schema';
import { SettingsService } from '../platform/settings.service';
import { body, feeState, membership } from './coaching.logic';
import type { GymUser } from './gym-auth';
import * as s from './gym.schemas';
import { TenantDb } from './tenant-db';

type Tx = Parameters<Parameters<TenantDb['run']>[1]>[0];

export function newInvite(expiryDays: number) {
  const token = randomBytes(32).toString('base64url');
  return {
    token,
    hash: createHash('sha256').update(token).digest('hex'),
    expiresAt: new Date(Date.now() + expiryDays * 86_400_000),
  };
}

/** A trainer sees and changes only their own clients; everyone else at the gym sees all of them. */
export const memberScope = (user: GymUser) =>
  user.role === 'trainer' ? eq(members.trainerId, user.profileId ?? '00000000-0000-0000-0000-000000000000') : undefined;

/** The member the caller means: their own record for a member, otherwise the id given, scoped. */
export async function requireMember(tx: Tx, user: GymUser, id: string) {
  const [member] = await tx
    .select()
    .from(members)
    .where(and(eq(members.tenantId, user.tenantId), eq(members.id, user.role === 'member' ? (user.profileId ?? id) : id), memberScope(user)));
  if (!member) throw new NotFoundException('Member not found');
  return member;
}

@Injectable()
export class PeopleService {
  constructor(
    private readonly tdb: TenantDb,
    private readonly settings: SettingsService,
  ) {}

  private async inviteDays() {
    return (await this.settings.all()).onboarding.inviteExpiryDays;
  }

  /** Finds or creates the person for a mobile number, and gives them an invite for this gym and role. */
  private async addPerson(tx: Tx, user: GymUser, input: { name: string; phone: string }, role: 'member' | 'trainer' | 'admin' | 'accountant' | 'receptionist', days: number) {
    const result = await tx.execute<{ id: string }>(sql`select fitcheq.ensure_user(${input.phone}, ${input.name}) as id`);
    const person = { id: result.rows[0].id };
    const invite = newInvite(days);
    await tx
      .insert(userAssignments)
      .values({ userId: person.id, tenantId: user.tenantId, role, inviteTokenHash: invite.hash, inviteExpiresAt: invite.expiresAt })
      .onConflictDoUpdate({
        target: [userAssignments.userId, userAssignments.tenantId, userAssignments.role],
        set: { active: true, inviteTokenHash: invite.hash, inviteExpiresAt: invite.expiresAt },
        // Someone who already accepted keeps working: only reactivate, do not reopen an invite.
        setWhere: sql`${userAssignments.acceptedAt} is null`,
      });
    await tx
      .update(userAssignments)
      .set({ active: true })
      .where(and(eq(userAssignments.userId, person.id), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, role)));
    const [row] = await tx
      .select({ accepted: userAssignments.acceptedAt })
      .from(userAssignments)
      .where(and(eq(userAssignments.userId, person.id), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, role)));
    return { userId: person.id, inviteToken: row?.accepted ? null : invite.token };
  }

  private async requireTrainer(tx: Tx, user: GymUser, trainerId: string) {
    const [t] = await tx
      .select({ id: staff.id })
      .from(staff)
      .where(and(eq(staff.tenantId, user.tenantId), eq(staff.id, trainerId), eq(staff.role, 'trainer'), eq(staff.active, true)));
    if (!t) throw new BadRequestException('That trainer was not found');
  }

  private async requireFeePlan(tx: Tx, user: GymUser, planId: string) {
    const [p] = await tx
      .select()
      .from(feePlans)
      .where(and(eq(feePlans.tenantId, user.tenantId), eq(feePlans.id, planId), eq(feePlans.active, true)));
    if (!p) throw new BadRequestException('That fee plan was not found');
    return p;
  }

  /* ------------------------------------------------------------------ members */

  async createMember(user: GymUser, input: s.CreateMember) {
    const days = await this.inviteDays();
    try {
      return await this.tdb.run(user, async (tx) => {
        if (input.trainerId) await this.requireTrainer(tx, user, input.trainerId);
        if (input.feePlanId) await this.requireFeePlan(tx, user, input.feePlanId);
        const person = await this.addPerson(tx, user, input, 'member', days);
        const [counter] = await tx
          .insert(memberCounters)
          .values({ tenantId: user.tenantId, lastNumber: 1 })
          .onConflictDoUpdate({ target: memberCounters.tenantId, set: { lastNumber: sql`${memberCounters.lastNumber} + 1` } })
          .returning();
        const [primary] = await tx.select({ id: branches.id }).from(branches).where(and(eq(branches.tenantId, user.tenantId), eq(branches.isPrimary, true)));
        const { weightKg, ...fields } = input;
        const [member] = await tx
          .insert(members)
          .values({
            ...fields,
            tenantId: user.tenantId,
            userId: person.userId,
            branchId: primary?.id,
            memberNo: counter.lastNumber,
            joinedOn: input.joinedOn ?? today(),
            startWeightKg: weightKg,
          })
          .returning();
        if (weightKg) {
          await tx.insert(weightEntries).values({ tenantId: user.tenantId, memberId: member.id, onDate: member.joinedOn, weightGrams: Math.round(weightKg * 1000) });
        }
        return { member, inviteToken: person.inviteToken };
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('This person is already a member of the gym');
      throw error;
    }
  }

  async listMembers(user: GymUser, q: z.infer<typeof s.listMembersSchema>) {
    const now = today();
    const rows = await this.tdb.run(user, (tx) =>
      tx
        .select({ member: members, trainerName: staff.name })
        .from(members)
        .leftJoin(staff, eq(staff.id, members.trainerId))
        .where(
          and(
            eq(members.tenantId, user.tenantId),
            eq(members.status, q.status),
            memberScope(user),
            q.trainerId ? eq(members.trainerId, q.trainerId) : undefined,
            q.unassigned ? isNull(members.trainerId) : undefined,
            q.q ? or(ilike(members.name, `%${q.q}%`), ilike(members.phone, `%${q.q}%`)) : undefined,
          ),
        )
        .orderBy(asc(members.name))
        .limit(1000),
    );
    const items = rows.map((r) => ({ ...r.member, trainerName: r.trainerName, fee: feeState(r.member.paidUntil, now), membership: membership(r.member.paidUntil, now) }));
    if (q.fee === 'not_set') return items.filter((m) => m.membership.status === 'not_set');
    return q.fee ? items.filter((m) => m.fee === q.fee) : items;
  }

  async memberDetail(user: GymUser, id: string) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, id);
      const [weights, payments, trainer, plan, login] = await Promise.all([
        tx.select().from(weightEntries).where(eq(weightEntries.memberId, member.id)).orderBy(desc(weightEntries.onDate)).limit(60),
        user.role === 'trainer' || user.role === 'member'
          ? Promise.resolve([])
          : tx
              .select({ payment: memberPayments, planName: feePlans.name })
              .from(memberPayments)
              .leftJoin(feePlans, eq(feePlans.id, memberPayments.feePlanId))
              .where(eq(memberPayments.memberId, member.id))
              .orderBy(desc(memberPayments.paidOn))
              .limit(24)
              .then((rows) => rows.map((r) => ({ ...r.payment, planName: r.planName }))),
        member.trainerId ? tx.select({ id: staff.id, name: staff.name, phone: staff.phone }).from(staff).where(eq(staff.id, member.trainerId)) : Promise.resolve([]),
        member.feePlanId ? tx.select().from(feePlans).where(eq(feePlans.id, member.feePlanId)) : Promise.resolve([]),
        tx
          .select({ active: userAssignments.active, acceptedAt: userAssignments.acceptedAt })
          .from(userAssignments)
          .where(and(eq(userAssignments.userId, member.userId), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, 'member'))),
      ]);
      const latest = weights[0]?.weightGrams ? weights[0].weightGrams / 1000 : null;
      // The first weigh-in is the start weight until someone sets one. (`weights` is newest first and capped, so ask for the oldest.)
      const [first] = member.startWeightKg == null ? await tx.select({ g: weightEntries.weightGrams }).from(weightEntries).where(eq(weightEntries.memberId, member.id)).orderBy(asc(weightEntries.onDate)).limit(1) : [];
      return {
        ...member,
        trainer: trainer[0] ?? null,
        feePlan: plan[0] ?? null,
        /** The plan the console shows: the fee plan's name, 'Custom' for an agreed fee, else null. */
        planName: plan[0]?.name ?? (member.customFeePaise != null ? 'Custom' : null),
        startWeightKg: member.startWeightKg ?? (first ? first.g / 1000 : null),
        fee: feeState(member.paidUntil, today()),
        membership: membership(member.paidUntil, today()),
        currentWeightKg: latest,
        ...body(member.heightCm, latest, member.idealWeightKg),
        weights: weights.map((w) => ({ onDate: w.onDate, weightKg: w.weightGrams / 1000 })),
        payments,
        login: { enabled: login[0]?.active ?? false, accepted: !!login[0]?.acceptedAt },
      };
    });
  }

  async updateMember(user: GymUser, id: string, changes: z.infer<typeof s.updateMemberSchema>) {
    return this.tdb.run(user, async (tx) => {
      if (changes.trainerId) await this.requireTrainer(tx, user, changes.trainerId);
      if (changes.feePlanId) await this.requireFeePlan(tx, user, changes.feePlanId);
      const [member] = await tx
        .update(members)
        .set({ ...changes, updatedAt: new Date() })
        .where(and(eq(members.tenantId, user.tenantId), eq(members.id, id), sql`${members.status} <> 'archived'`))
        .returning();
      if (!member) throw new NotFoundException('Member not found');
      return member;
    });
  }

  /** Archiving keeps the history and switches the login off; it never deletes (a deletion request is a separate process). */
  async archiveMember(user: GymUser, id: string) {
    await this.tdb.run(user, async (tx) => {
      const [member] = await tx
        .update(members)
        .set({ status: 'archived', trainerId: null, updatedAt: new Date() })
        .where(and(eq(members.tenantId, user.tenantId), eq(members.id, id), sql`${members.status} <> 'archived'`))
        .returning();
      if (!member) throw new NotFoundException('Member not found');
      await tx
        .update(userAssignments)
        .set({ active: false })
        .where(and(eq(userAssignments.userId, member.userId), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, 'member')));
    });
  }

  async setLogin(user: GymUser, id: string, enabled: boolean) {
    await this.tdb.run(user, async (tx) => {
      const [member] = await tx.select().from(members).where(and(eq(members.tenantId, user.tenantId), eq(members.id, id)));
      if (!member || member.status === 'archived') throw new NotFoundException('Member not found');
      await tx
        .update(userAssignments)
        .set({ active: enabled })
        .where(and(eq(userAssignments.userId, member.userId), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, 'member')));
    });
  }

  async addWeight(user: GymUser, id: string, input: z.infer<typeof s.weightSchema>) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, id);
      // A member's own health data is stored only after they accepted the privacy notice.
      if (user.role === 'member' && !member.consentAt) throw new ConflictException('Please read and accept the privacy notice first');
      const onDate = input.onDate ?? today();
      if (onDate > today()) throw new BadRequestException('A weight cannot be dated in the future');
      const weightGrams = Math.round(input.weightKg * 1000);
      await tx
        .insert(weightEntries)
        .values({ tenantId: user.tenantId, memberId: member.id, onDate, weightGrams })
        .onConflictDoUpdate({ target: [weightEntries.memberId, weightEntries.onDate], set: { weightGrams } });
      return { onDate, weightKg: input.weightKg };
    });
  }

  /** A fresh link for someone who has not set a password yet; the earlier link stops working. */
  async reissueInvite(user: GymUser, kind: 'member' | 'staff', id: string) {
    const days = await this.inviteDays();
    return this.tdb.run(user, async (tx) => {
      const [row] =
        kind === 'member'
          ? await tx.select({ userId: members.userId, role: sql<string>`'member'` }).from(members).where(and(eq(members.tenantId, user.tenantId), eq(members.id, id)))
          : await tx.select({ userId: staff.userId, role: sql<string>`${staff.role}` }).from(staff).where(and(eq(staff.tenantId, user.tenantId), eq(staff.id, id)));
      if (!row) throw new NotFoundException('Not found');
      const invite = newInvite(days);
      const updated = await tx
        .update(userAssignments)
        .set({ inviteTokenHash: invite.hash, inviteExpiresAt: invite.expiresAt })
        .where(and(eq(userAssignments.userId, row.userId), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, row.role as never), isNull(userAssignments.acceptedAt)))
        .returning({ userId: userAssignments.userId });
      if (!updated.length) throw new ConflictException('This person has already set up their account');
      return { inviteToken: invite.token };
    });
  }

  /* ------------------------------------------------------------------ fees and payments */

  /** Each plan with how many active members are on it. */
  listFeePlans(user: GymUser) {
    return this.tdb.run(user, async (tx) => {
      const [plans, counts] = await Promise.all([
        tx.select().from(feePlans).where(eq(feePlans.tenantId, user.tenantId)).orderBy(asc(feePlans.months), asc(feePlans.name)),
        tx
          .select({ planId: members.feePlanId, n: sql<number>`count(*)::int` })
          .from(members)
          .where(and(eq(members.tenantId, user.tenantId), eq(members.status, 'active')))
          .groupBy(members.feePlanId),
      ]);
      return plans.map((p) => ({ ...p, members: counts.find((c) => c.planId === p.id)?.n ?? 0 }));
    });
  }

  createFeePlan(user: GymUser, input: z.infer<typeof s.feePlanSchema>) {
    return this.tdb.run(user, async (tx) => (await tx.insert(feePlans).values({ ...input, tenantId: user.tenantId }).returning())[0]);
  }

  async deleteFeePlan(user: GymUser, id: string) {
    await this.tdb.run(user, async (tx) => {
      const [used] = await tx.select({ n: sql<number>`count(*)::int` }).from(members).where(and(eq(members.tenantId, user.tenantId), eq(members.feePlanId, id)));
      if (used.n > 0) throw new ConflictException('Members still use this fee plan. Retire it instead of deleting it.');
      const gone = await tx.delete(feePlans).where(and(eq(feePlans.tenantId, user.tenantId), eq(feePlans.id, id))).returning({ id: feePlans.id });
      if (!gone.length) throw new NotFoundException('Fee plan not found');
    });
  }

  /** What a member may change about themselves. */
  async updateOwnProfile(user: GymUser, changes: z.infer<typeof s.ownProfileSchema>) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, user.profileId ?? '');
      const [row] = await tx.update(members).set({ ...changes, updatedAt: new Date() }).where(eq(members.id, member.id)).returning();
      return row;
    });
  }

  /** A trainer sets a client's ideal and target weight. Unrealistic values are refused by the schema. */
  async setGoalWeights(user: GymUser, id: string, input: z.infer<typeof s.coachGoalSchema>) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, id);
      const [row] = await tx.update(members).set({ ...input, updatedAt: new Date() }).where(eq(members.id, member.id)).returning();
      return { idealWeightKg: row.idealWeightKg, targetWeightKg: row.targetWeightKg, startWeightKg: row.startWeightKg, goal: row.goal };
    });
  }

  async acceptConsent(user: GymUser, version: string) {
    return this.tdb.run(user, async (tx) => {
      const member = await requireMember(tx, user, user.profileId ?? '');
      await tx.update(members).set({ consentAt: new Date(), consentVersion: version }).where(eq(members.id, member.id));
      return { consentAt: new Date().toISOString(), consentVersion: version };
    });
  }

  updateFeePlan(user: GymUser, id: string, changes: z.infer<typeof s.updateFeePlanSchema>) {
    return this.tdb.run(user, async (tx) => {
      const [plan] = await tx.update(feePlans).set(changes).where(and(eq(feePlans.tenantId, user.tenantId), eq(feePlans.id, id))).returning();
      if (!plan) throw new NotFoundException('Fee plan not found');
      return plan;
    });
  }

  /**
   * Records money received and extends the member's paid-until date. A member who is still paid up
   * continues from their current end date; one who has lapsed starts from the payment day.
   */
  async recordPayment(user: GymUser, memberId: string, input: z.infer<typeof s.paymentSchema>) {
    return this.tdb.run(user, async (tx) => {
      const [member] = await tx
        .select()
        .from(members)
        .where(and(eq(members.tenantId, user.tenantId), eq(members.id, memberId), sql`${members.status} <> 'archived'`));
      if (!member) throw new NotFoundException('Member not found');
      const feePlanId = input.feePlanId ?? member.feePlanId;
      if (input.feePlanId) await this.requireFeePlan(tx, user, input.feePlanId);
      const plan = feePlanId ? (await tx.select().from(feePlans).where(eq(feePlans.id, feePlanId)))[0] : undefined;
      const paidOn = input.paidOn ?? today();
      if (paidOn > today()) throw new BadRequestException('A payment cannot be dated in the future');
      let periodStart: string;
      let periodEnd: string;
      if (input.paidThrough) {
        // The owner names the paid-through date. It cannot come before the payment itself.
        if (input.paidThrough < paidOn) throw new BadRequestException('Paid-through date must be on or after the payment date.');
        periodStart = paidOn;
        periodEnd = input.paidThrough;
      } else {
        const months = input.months ?? plan?.months;
        if (!months) throw new BadRequestException('Say how many months this payment covers, or give the member a fee plan');
        periodStart = member.paidUntil && member.paidUntil >= paidOn ? addDays(member.paidUntil, 1) : paidOn;
        periodEnd = addDays(addMonths(periodStart, months), -1);
      }
      const [payment] = await tx
        .insert(memberPayments)
        .values({
          tenantId: user.tenantId, memberId, feePlanId, amountPaise: input.amountPaise, paidOn,
          method: input.method, reference: input.reference, periodStart, periodEnd, recordedBy: user.id,
        })
        .returning();
      await tx.update(members).set({ paidUntil: periodEnd, feePlanId, updatedAt: new Date() }).where(eq(members.id, memberId));
      return { payment, paidUntil: periodEnd };
    });
  }

  /* ------------------------------------------------------------------ staff */

  async createStaff(user: GymUser, input: z.infer<typeof s.createStaffSchema>) {
    const days = await this.inviteDays();
    try {
      return await this.tdb.run(user, async (tx) => {
        const person = await this.addPerson(tx, user, input, input.role, days);
        const [row] = await tx
          .insert(staff)
          .values({ tenantId: user.tenantId, userId: person.userId, role: input.role, name: input.name, phone: input.phone, email: input.email, speciality: input.speciality, bio: input.bio, experienceYears: input.experienceYears, certification: input.certification, floorHours: input.floorHours })
          .returning();
        return { staff: row, inviteToken: person.inviteToken };
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('This person is already on the gym\'s staff');
      throw error;
    }
  }

  async listStaff(user: GymUser) {
    const rows = await this.tdb.run(user, async (tx) => {
      const people = await tx.select().from(staff).where(eq(staff.tenantId, user.tenantId)).orderBy(desc(staff.active), asc(staff.name));
      const counts = await tx
        .select({ trainerId: members.trainerId, n: sql<number>`count(*)::int` })
        .from(members)
        .where(and(eq(members.tenantId, user.tenantId), eq(members.status, 'active')))
        .groupBy(members.trainerId);
      return people.map((p) => ({ ...p, clients: counts.find((c) => c.trainerId === p.id)?.n ?? 0 }));
    });
    return user.role === 'trainer' ? rows.filter((r) => r.role === 'trainer' && r.active) : rows;
  }

  updateStaff(user: GymUser, id: string, changes: z.infer<typeof s.updateStaffSchema>) {
    return this.tdb.run(user, async (tx) => {
      const [row] = await tx.update(staff).set(changes).where(and(eq(staff.tenantId, user.tenantId), eq(staff.id, id))).returning();
      if (!row) throw new NotFoundException('Staff member not found');
      if (changes.active !== undefined) {
        await tx
          .update(userAssignments)
          .set({ active: changes.active })
          .where(and(eq(userAssignments.userId, row.userId), eq(userAssignments.tenantId, user.tenantId), eq(userAssignments.role, row.role)));
        // A removed trainer's clients stay, unassigned, ready to be given to someone else.
        if (!changes.active && row.role === 'trainer') {
          await tx.update(members).set({ trainerId: null }).where(and(eq(members.tenantId, user.tenantId), eq(members.trainerId, id)));
        }
      }
      return row;
    });
  }
}
