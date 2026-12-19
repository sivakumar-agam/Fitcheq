import { seedStarterContent } from '../gym/starter-content';
import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { PasswordHasher } from '@nestjs/authentication';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, desc, eq, gt, ilike, inArray, isNotNull, isNull, or, sql } from 'drizzle-orm';
import { createHash, randomBytes } from 'node:crypto';
import { addDays, today } from '../common/dates';
import { isUniqueViolation, type Database, type Executor } from '../db/database';
import {
  branches,
  saasInvoices,
  saasPlans,
  subscriptionEvents,
  subscriptions,
  tenants,
  userAssignments,
  users,
  type BillingCycle,
  type TenantStatus,
} from '../db/schema';
import { AuditService } from './audit.service';
import { accessLevel, BillingService } from './billing.service';
import { SettingsService } from './settings.service';

type GymDetails = Partial<
  Pick<typeof tenants.$inferInsert, 'legalName' | 'gstin' | 'phone' | 'email' | 'address' | 'city' | 'state' | 'notes'>
> & { name: string };

export interface NewGym {
  gym: GymDetails;
  owner: { name: string; phone: string; email?: string };
  planId: string;
  cycle: BillingCycle;
  trialDays?: number;
}

const hashToken = (token: string) => createHash('sha256').update(token).digest('hex');

function slugify(name: string) {
  const slug = name
    .toLowerCase()
    .normalize('NFKD')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 40);
  return slug || 'gym';
}

@Injectable()
export class GymsService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly billing: BillingService,
    private readonly settings: SettingsService,
    private readonly audit: AuditService,
    private readonly passwordHasher: PasswordHasher,
  ) {}

  /**
   * Creates everything a gym needs in one transaction: the gym, its first branch, the owner's
   * account and invite, and a trial subscription.
   *   - created by an admin: active at once, the trial starts today
   *   - self sign-up: waits for approval when the platform requires it; the trial starts on approval
   */
  async create(input: NewGym, source: 'admin' | 'self_signup') {
    const config = (await this.settings.all()).onboarding;
    const waits = source === 'self_signup' && config.requireApproval;
    const base = slugify(input.gym.name);
    const taken = await this.db.select({ slug: tenants.slug }).from(tenants).where(ilike(tenants.slug, `${base}%`));
    const slugs = new Set(taken.map((t) => t.slug));
    let slug = base;
    for (let n = 2; slugs.has(slug); n++) slug = `${base}-${n}`;

    try {
      return await this.db.transaction(async (tx) => {
        const plan = await this.billing.livePlan(tx, input.planId);
        const [tenant] = await tx
          .insert(tenants)
          .values({
            ...input.gym,
            slug,
            source,
            status: waits ? 'pending_approval' : 'active',
            approvedAt: waits ? null : new Date(),
          })
          .returning();
        await tx.insert(branches).values({
          tenantId: tenant.id,
          name: 'Main branch',
          address: input.gym.address,
          city: input.gym.city,
          phone: input.gym.phone,
          isPrimary: true,
        });
        // One account per mobile number: an existing person is reused, never overwritten.
        const [owner] = await tx
          .insert(users)
          .values({ phone: input.owner.phone, name: input.owner.name, email: input.owner.email })
          .onConflictDoUpdate({ target: users.phone, set: { updatedAt: new Date(), email: sql`coalesce(${users.email}, excluded.email)` } })
          .returning();
        const invite = waits ? null : this.newInvite(config.inviteExpiryDays);
        await tx.insert(userAssignments).values({
          userId: owner.id,
          tenantId: tenant.id,
          role: 'owner',
          inviteTokenHash: invite?.hash,
          inviteExpiresAt: invite?.expiresAt,
        });
        await seedStarterContent(tx, tenant.id, tenant.name);
        await this.billing.createSubscription(tx, {
          tenantId: tenant.id,
          plan,
          cycle: input.cycle,
          trialEndsOn: waits ? null : addDays(today(), input.trialDays ?? plan.trialDays),
        });
        await this.audit.record(tx, {
          action: source === 'admin' ? 'gym.onboarded' : 'gym.signed_up',
          targetType: 'gym',
          targetId: tenant.id,
          tenantId: tenant.id,
          summary: source === 'admin' ? `Onboarded ${tenant.name} on ${plan.name}` : `${tenant.name} signed up for ${plan.name}`,
          actorName: source === 'self_signup' ? `${input.owner.name} (sign-up)` : undefined,
        });
        return { tenant, inviteToken: invite?.token ?? null };
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('A gym with this name was just created. Try again.');
      throw error;
    }
  }

  private newInvite(expiryDays: number) {
    const token = randomBytes(32).toString('base64url');
    return { token, hash: hashToken(token), expiresAt: new Date(Date.now() + expiryDays * 86_400_000) };
  }

  async list(filter: { status?: TenantStatus; q?: string }) {
    const rows = await this.db
      .select({ tenant: tenants, subscription: subscriptions, planName: saasPlans.name })
      .from(tenants)
      .leftJoin(subscriptions, eq(subscriptions.tenantId, tenants.id))
      .leftJoin(saasPlans, eq(saasPlans.id, subscriptions.planId))
      .where(
        and(
          filter.status ? eq(tenants.status, filter.status) : undefined,
          filter.q
            ? or(ilike(tenants.name, `%${filter.q}%`), ilike(tenants.city, `%${filter.q}%`), ilike(tenants.phone, `%${filter.q}%`))
            : undefined,
        ),
      )
      .orderBy(desc(tenants.createdAt))
      .limit(500);
    const owners = await this.owners(this.db, rows.map((r) => r.tenant.id));
    return rows.map((r) => ({
      ...r.tenant,
      owner: owners.find((o) => o.tenantId === r.tenant.id) ?? null,
      subscription: r.subscription && { ...r.subscription, planName: r.planName },
      access: accessLevel(r.tenant.status, r.subscription?.state ?? null),
    }));
  }

  private async owners(executor: Executor, tenantIds: string[]) {
    if (!tenantIds.length) return [];
    return executor
      .select({
        tenantId: userAssignments.tenantId,
        userId: users.id,
        name: users.name,
        phone: users.phone,
        email: users.email,
        acceptedAt: userAssignments.acceptedAt,
        inviteExpiresAt: userAssignments.inviteExpiresAt,
      })
      .from(userAssignments)
      .innerJoin(users, eq(users.id, userAssignments.userId))
      .where(and(inArray(userAssignments.tenantId, tenantIds), eq(userAssignments.role, 'owner')));
  }

  async detail(id: string) {
    const [row] = await this.db
      .select({ tenant: tenants, subscription: subscriptions, plan: saasPlans })
      .from(tenants)
      .leftJoin(subscriptions, eq(subscriptions.tenantId, tenants.id))
      .leftJoin(saasPlans, eq(saasPlans.id, subscriptions.planId))
      .where(eq(tenants.id, id));
    if (!row) throw new NotFoundException('Gym not found');
    const [owners, gymBranches, invoices, events, counts] = await Promise.all([
      this.owners(this.db, [id]),
      this.db.select().from(branches).where(eq(branches.tenantId, id)),
      this.db.select().from(saasInvoices).where(eq(saasInvoices.tenantId, id)).orderBy(desc(saasInvoices.createdAt)).limit(50),
      this.db.select().from(subscriptionEvents).where(eq(subscriptionEvents.tenantId, id)).orderBy(desc(subscriptionEvents.createdAt)).limit(50),
      this.db
        .select({ role: userAssignments.role, n: sql<number>`count(*)::int` })
        .from(userAssignments)
        .where(and(eq(userAssignments.tenantId, id), eq(userAssignments.active, true)))
        .groupBy(userAssignments.role),
    ]);
    return {
      ...row.tenant,
      owners,
      branches: gymBranches,
      subscription: row.subscription && { ...row.subscription, plan: row.plan },
      access: accessLevel(row.tenant.status, row.subscription?.state ?? null),
      invoices,
      events,
      people: Object.fromEntries(counts.map((c) => [c.role, c.n])),
    };
  }

  async update(id: string, changes: Partial<GymDetails>) {
    return this.db.transaction(async (tx) => {
      const [tenant] = await tx.update(tenants).set({ ...changes, updatedAt: new Date() }).where(eq(tenants.id, id)).returning();
      if (!tenant) throw new NotFoundException('Gym not found');
      await this.audit.record(tx, {
        action: 'gym.updated',
        targetType: 'gym',
        targetId: id,
        tenantId: id,
        summary: `Updated ${tenant.name}: ${Object.keys(changes).join(', ')}`,
        data: changes,
      });
      return tenant;
    });
  }

  /** Moves a gym between statuses; the WHERE on the current status makes two admins acting at once safe. */
  private async setStatus(
    tx: Executor,
    id: string,
    from: TenantStatus[],
    to: TenantStatus,
    action: string,
    reason: string | null,
    extra: Partial<typeof tenants.$inferInsert> = {},
  ) {
    const [tenant] = await tx
      .update(tenants)
      .set({ ...extra, status: to, statusReason: reason, updatedAt: new Date() })
      .where(and(eq(tenants.id, id), inArray(tenants.status, from)))
      .returning();
    if (!tenant) {
      const [exists] = await tx.select({ status: tenants.status }).from(tenants).where(eq(tenants.id, id));
      if (!exists) throw new NotFoundException('Gym not found');
      throw new ConflictException(`A gym that is ${exists.status.replace('_', ' ')} cannot be moved to ${to}`);
    }
    await this.audit.record(tx, {
      action,
      targetType: 'gym',
      targetId: id,
      tenantId: id,
      summary: `${action.split('.')[1].replace('_', ' ')} ${tenant.name}${reason ? `: ${reason}` : ''}`,
    });
    return tenant;
  }

  /** Approval starts the trial clock and issues the owner's invite. */
  async approve(id: string) {
    const config = (await this.settings.all()).onboarding;
    return this.db.transaction(async (tx) => {
      const tenant = await this.setStatus(tx, id, ['pending_approval'], 'active', 'gym.approved', null, { approvedAt: new Date() });
      const [sub] = await tx
        .select({ trialDays: saasPlans.trialDays })
        .from(subscriptions)
        .innerJoin(saasPlans, eq(saasPlans.id, subscriptions.planId))
        .where(eq(subscriptions.tenantId, id));
      if (sub) {
        await tx
          .update(subscriptions)
          .set({ trialEndsOn: addDays(today(), sub.trialDays), updatedAt: new Date() })
          .where(and(eq(subscriptions.tenantId, id), isNull(subscriptions.trialEndsOn)));
      }
      const invite = this.newInvite(config.inviteExpiryDays);
      await tx
        .update(userAssignments)
        .set({ inviteTokenHash: invite.hash, inviteExpiresAt: invite.expiresAt })
        .where(and(eq(userAssignments.tenantId, id), eq(userAssignments.role, 'owner'), isNull(userAssignments.acceptedAt)));
      return { tenant, inviteToken: invite.token };
    });
  }

  reject(id: string, reason: string) {
    return this.db.transaction((tx) => this.setStatus(tx, id, ['pending_approval'], 'rejected', 'gym.rejected', reason));
  }

  suspend(id: string, reason: string) {
    return this.db.transaction((tx) =>
      this.setStatus(tx, id, ['active'], 'suspended', 'gym.suspended', reason, { suspendedAt: new Date() }),
    );
  }

  reactivate(id: string) {
    return this.db.transaction((tx) =>
      this.setStatus(tx, id, ['suspended'], 'active', 'gym.reactivated', null, { suspendedAt: null }),
    );
  }

  close(id: string, reason: string) {
    return this.db.transaction((tx) => this.setStatus(tx, id, ['active', 'suspended'], 'closed', 'gym.closed', reason));
  }

  /** A fresh link for an owner who has not set a password yet; the previous link stops working. */
  async reissueInvite(id: string) {
    const config = (await this.settings.all()).onboarding;
    const invite = this.newInvite(config.inviteExpiryDays);
    return this.db.transaction(async (tx) => {
      const updated = await tx
        .update(userAssignments)
        .set({ inviteTokenHash: invite.hash, inviteExpiresAt: invite.expiresAt })
        .where(and(eq(userAssignments.tenantId, id), eq(userAssignments.role, 'owner'), isNull(userAssignments.acceptedAt)))
        .returning();
      if (!updated.length) throw new ConflictException('The owner has already accepted the invite');
      await this.audit.record(tx, {
        action: 'gym.invite_reissued',
        targetType: 'gym',
        targetId: id,
        tenantId: id,
        summary: 'Issued a new owner invite link',
      });
      return { inviteToken: invite.token };
    });
  }

  /** The owner opens the invite link and chooses a password. Each link works once. */
  async acceptInvite(token: string, password: string) {
    const passwordHash = await this.passwordHasher.hash(password);
    return this.db.transaction(async (tx) => {
      const [assignment] = await tx
        .update(userAssignments)
        .set({ inviteTokenHash: null, inviteExpiresAt: null, acceptedAt: new Date() })
        .where(
          and(
            eq(userAssignments.inviteTokenHash, hashToken(token)),
            isNotNull(userAssignments.inviteExpiresAt),
            gt(userAssignments.inviteExpiresAt, new Date()),
          ),
        )
        .returning();
      if (!assignment) throw new NotFoundException('This invite link is invalid or has expired');
      // Someone who already has an account keeps their password: an invite must never reset it.
      const set = await tx
        .update(users)
        .set({ passwordHash, updatedAt: new Date() })
        .where(and(eq(users.id, assignment.userId), isNull(users.passwordHash)))
        .returning({ id: users.id });
      const [tenant] = await tx.select({ name: tenants.name }).from(tenants).where(eq(tenants.id, assignment.tenantId));
      await this.audit.record(tx, {
        action: 'gym.invite_accepted',
        targetType: 'gym',
        targetId: assignment.tenantId,
        tenantId: assignment.tenantId,
        summary: 'Owner accepted the invite and set a password',
        actorName: 'gym owner',
      });
      return { gymName: tenant?.name ?? '', passwordSet: set.length > 0 };
    });
  }
}
