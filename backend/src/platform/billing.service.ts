import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { AuthenticationContext } from '@nestjs/authentication';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, desc, eq, ne, notInArray, sql } from 'drizzle-orm';
import { addDays, addMonths, financialYear, today } from '../common/dates';
import { isUniqueViolation, type Database, type Executor } from '../db/database';
import {
  CYCLE_MONTHS,
  invoiceCounters,
  saasInvoices,
  saasPlans,
  subscriptionEvents,
  subscriptions,
  tenants,
  type BillingCycle,
  type SubscriptionState,
  type TenantStatus,
} from '../db/schema';
import { AuditService } from './audit.service';
import { SettingsService } from './settings.service';

type Plan = typeof saasPlans.$inferSelect;
type Subscription = typeof subscriptions.$inferSelect;

/** Price of one full cycle before tax, in paise. */
export function cyclePrice(plan: Pick<Plan, 'monthlyPricePaise' | 'cycleDiscounts'>, cycle: BillingCycle): number {
  const discount = plan.cycleDiscounts[cycle] ?? 0;
  return Math.round((plan.monthlyPricePaise * CYCLE_MONTHS[cycle] * (100 - discount)) / 100);
}

/** What a gym can do, from its own status and its subscription's state. */
export function accessLevel(status: TenantStatus, state: SubscriptionState | null): 'full' | 'read_only' | 'blocked' {
  if (status !== 'active' || !state) return 'blocked';
  if (state === 'trialing' || state === 'active' || state === 'past_due' || state === 'cancel_scheduled') return 'full';
  if (state === 'grace' || state === 'trial_expired') return 'read_only';
  return 'blocked';
}

@Injectable()
export class BillingService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly settings: SettingsService,
    private readonly audit: AuditService,
    private readonly context: AuthenticationContext,
  ) {}

  async livePlan(executor: Executor, planId: string): Promise<Plan> {
    const [plan] = await executor.select().from(saasPlans).where(eq(saasPlans.id, planId));
    if (!plan) throw new NotFoundException('Plan not found');
    if (plan.status !== 'live') throw new ConflictException(`Plan "${plan.name}" is not live`);
    return plan;
  }

  /** Starts a gym's subscription in trial. `trialEndsOn` null means the trial clock has not started (awaiting approval). */
  async createSubscription(
    tx: Executor,
    input: { tenantId: string; plan: Plan; cycle: BillingCycle; trialEndsOn: string | null },
  ) {
    await tx.insert(subscriptions).values({
      tenantId: input.tenantId,
      planId: input.plan.id,
      state: 'trialing',
      cycle: input.cycle,
      cyclePricePaise: cyclePrice(input.plan, input.cycle),
      trialEndsOn: input.trialEndsOn,
    });
    await this.event(tx, input.tenantId, null, 'trialing', `Subscribed to ${input.plan.name} (${input.cycle})`);
  }

  private async event(tx: Executor, tenantId: string, from: string | null, to: string, reason: string, actor?: string) {
    await tx.insert(subscriptionEvents).values({
      tenantId,
      fromState: from,
      toState: to,
      reason,
      actor: actor ?? this.context.user?.name ?? 'system',
    });
  }

  private async subscriptionOf(executor: Executor, tenantId: string) {
    const [row] = await executor
      .select({ subscription: subscriptions, plan: saasPlans })
      .from(subscriptions)
      .innerJoin(saasPlans, eq(saasPlans.id, subscriptions.planId))
      .where(eq(subscriptions.tenantId, tenantId));
    if (!row) throw new NotFoundException('This gym has no subscription');
    return row;
  }

  /** Moves a subscription from one of `from` to `to`, or throws 409 if it is no longer in one of them. */
  private async transition(
    tx: Executor,
    tenantId: string,
    from: SubscriptionState[],
    to: SubscriptionState,
    reason: string,
    changes: Partial<typeof subscriptions.$inferInsert> = {},
    actor?: string,
  ): Promise<Subscription | null> {
    const [before] = await tx.select().from(subscriptions).where(eq(subscriptions.tenantId, tenantId));
    if (!before || !from.includes(before.state)) return null;
    const [after] = await tx
      .update(subscriptions)
      .set({ ...changes, state: to, updatedAt: new Date() })
      .where(and(eq(subscriptions.tenantId, tenantId), eq(subscriptions.state, before.state)))
      .returning();
    if (!after) return null;
    await this.event(tx, tenantId, before.state, to, reason, actor);
    return after;
  }

  /**
   * Issues the invoice for the gym's next period: from the end of the trial for a gym that has never paid,
   * otherwise from the end of the period it has paid up to.
   */
  async generateInvoice(tenantId: string, actor?: string) {
    try {
      return await this.db.transaction(async (tx) => {
        const { subscription, plan } = await this.subscriptionOf(tx, tenantId);
        if (subscription.state === 'cancelled') throw new ConflictException('The subscription is cancelled');
        const config = (await this.settings.all(tx)).billing;
        const issuedOn = today();
        const periodStart = subscription.currentPeriodEnd ?? subscription.trialEndsOn ?? issuedOn;
        const periodEnd = addMonths(periodStart, CYCLE_MONTHS[subscription.cycle]);

        const [earlier] = await tx
          .select({ id: saasInvoices.id })
          .from(saasInvoices)
          .where(and(eq(saasInvoices.tenantId, tenantId), ne(saasInvoices.status, 'void')))
          .limit(1);
        const setupFee = earlier ? 0 : plan.setupFeePaise;
        const subtotal = subscription.cyclePricePaise + setupFee;
        const tax = Math.round((subtotal * config.gstPercent) / 100);

        const year = financialYear(issuedOn);
        const [counter] = await tx
          .insert(invoiceCounters)
          .values({ financialYear: year, lastNumber: 1 })
          .onConflictDoUpdate({
            target: invoiceCounters.financialYear,
            set: { lastNumber: sql`${invoiceCounters.lastNumber} + 1` },
          })
          .returning();

        const [invoice] = await tx
          .insert(saasInvoices)
          .values({
            number: `${config.invoicePrefix}/${year}/${String(counter.lastNumber).padStart(4, '0')}`,
            tenantId,
            planName: setupFee ? `${plan.name} + setup fee` : plan.name,
            cycle: subscription.cycle,
            periodStart,
            periodEnd,
            subtotalPaise: subtotal,
            taxPercent: config.gstPercent,
            taxPaise: tax,
            totalPaise: subtotal + tax,
            issuedOn,
            dueOn: addDays(issuedOn > periodStart ? issuedOn : periodStart, config.invoiceDueDays),
          })
          .returning();
        await this.audit.record(tx, {
          action: 'invoice.issued',
          targetType: 'invoice',
          targetId: invoice.id,
          tenantId,
          summary: `Issued invoice ${invoice.number}`,
          actorName: actor,
        });
        return invoice;
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('An invoice for the next period already exists');
      throw error;
    }
  }

  /** Records a payment received outside the system, and starts or renews the period it pays for. */
  async markPaid(invoiceId: string, input: { method: string; reference?: string }) {
    const admin = this.context.requireUser();
    return this.db.transaction(async (tx) => {
      const [invoice] = await tx
        .update(saasInvoices)
        .set({
          status: 'paid',
          paidAt: new Date(),
          paymentMethod: input.method,
          paymentReference: input.reference ?? null,
          recordedBy: admin.id,
        })
        .where(and(eq(saasInvoices.id, invoiceId), eq(saasInvoices.status, 'open')))
        .returning();
      if (!invoice) throw new ConflictException('Only an open invoice can be marked paid');

      const [subscription] = await tx.select().from(subscriptions).where(eq(subscriptions.tenantId, invoice.tenantId));
      if (subscription && (!subscription.currentPeriodEnd || invoice.periodEnd > subscription.currentPeriodEnd)) {
        const period = {
          currentPeriodStart: invoice.periodStart,
          currentPeriodEnd: invoice.periodEnd,
          pastDueSince: null,
          graceEndsOn: null,
        };
        const moved = await this.transition(
          tx,
          invoice.tenantId,
          ['trialing', 'trial_expired', 'active', 'past_due', 'grace', 'suspended'],
          'active',
          `Invoice ${invoice.number} paid`,
          period,
        );
        // Cancelled or cancelling: the period is still recorded, the state is left alone.
        if (!moved) await tx.update(subscriptions).set(period).where(eq(subscriptions.tenantId, invoice.tenantId));
      }
      await this.audit.record(tx, {
        action: 'invoice.paid',
        targetType: 'invoice',
        targetId: invoice.id,
        tenantId: invoice.tenantId,
        summary: `Marked invoice ${invoice.number} paid (${input.method})`,
        data: input,
      });
      return invoice;
    });
  }

  async voidInvoice(invoiceId: string, reason: string) {
    return this.db.transaction(async (tx) => {
      const [invoice] = await tx
        .update(saasInvoices)
        .set({ status: 'void' })
        .where(and(eq(saasInvoices.id, invoiceId), eq(saasInvoices.status, 'open')))
        .returning();
      if (!invoice) throw new ConflictException('Only an open invoice can be voided');
      await this.audit.record(tx, {
        action: 'invoice.voided',
        targetType: 'invoice',
        targetId: invoice.id,
        tenantId: invoice.tenantId,
        summary: `Voided invoice ${invoice.number}: ${reason}`,
      });
      return invoice;
    });
  }

  /** Takes effect from the next invoice; the period already paid for is not re-priced. */
  async changePlan(tenantId: string, planId: string, cycle: BillingCycle) {
    return this.db.transaction(async (tx) => {
      const plan = await this.livePlan(tx, planId);
      const [updated] = await tx
        .update(subscriptions)
        .set({ planId, cycle, cyclePricePaise: cyclePrice(plan, cycle), updatedAt: new Date() })
        .where(and(eq(subscriptions.tenantId, tenantId), ne(subscriptions.state, 'cancelled')))
        .returning();
      if (!updated) throw new ConflictException('This gym has no subscription that can be changed');
      await this.event(tx, tenantId, updated.state, updated.state, `Plan changed to ${plan.name} (${cycle})`);
      await this.audit.record(tx, {
        action: 'subscription.plan_changed',
        targetType: 'subscription',
        targetId: updated.id,
        tenantId,
        summary: `Changed plan to ${plan.name} (${cycle})`,
      });
      return updated;
    });
  }

  async extendTrial(tenantId: string, days: number) {
    return this.db.transaction(async (tx) => {
      const { subscription } = await this.subscriptionOf(tx, tenantId);
      const base = subscription.trialEndsOn && subscription.trialEndsOn > today() ? subscription.trialEndsOn : today();
      const trialEndsOn = addDays(base, days);
      const updated = await this.transition(
        tx,
        tenantId,
        ['trialing', 'trial_expired'],
        'trialing',
        `Trial extended by ${days} days to ${trialEndsOn}`,
        { trialEndsOn },
      );
      if (!updated) throw new ConflictException('Only a gym in trial can have its trial extended');
      // An invoice issued for the old trial end no longer matches the period: withdraw it.
      await tx
        .update(saasInvoices)
        .set({ status: 'void' })
        .where(and(eq(saasInvoices.tenantId, tenantId), eq(saasInvoices.status, 'open')));
      await this.audit.record(tx, {
        action: 'subscription.trial_extended',
        targetType: 'subscription',
        targetId: updated.id,
        tenantId,
        summary: `Extended trial by ${days} days to ${trialEndsOn}`,
      });
      return updated;
    });
  }

  /** A paid-up gym keeps access until its period ends; any other is cancelled at once. */
  async cancel(tenantId: string, reason: string) {
    return this.db.transaction(async (tx) => {
      const { subscription } = await this.subscriptionOf(tx, tenantId);
      const paidUp = subscription.state === 'active' && !!subscription.currentPeriodEnd;
      const updated = paidUp
        ? await this.transition(tx, tenantId, ['active'], 'cancel_scheduled', reason)
        : await this.transition(
            tx,
            tenantId,
            ['trialing', 'trial_expired', 'past_due', 'grace', 'suspended', 'cancel_scheduled'],
            'cancelled',
            reason,
            { cancelledAt: new Date() },
          );
      if (!updated) throw new ConflictException('The subscription is already cancelled');
      if (updated.state === 'cancelled') {
        await tx
          .update(saasInvoices)
          .set({ status: 'void' })
          .where(and(eq(saasInvoices.tenantId, tenantId), eq(saasInvoices.status, 'open')));
      }
      await this.audit.record(tx, {
        action: 'subscription.cancelled',
        targetType: 'subscription',
        targetId: updated.id,
        tenantId,
        summary: updated.state === 'cancelled' ? `Cancelled subscription: ${reason}` : `Scheduled cancellation at period end: ${reason}`,
      });
      return updated;
    });
  }

  async resume(tenantId: string) {
    return this.db.transaction(async (tx) => {
      const updated = await this.transition(tx, tenantId, ['cancel_scheduled'], 'active', 'Cancellation withdrawn');
      if (!updated) throw new ConflictException('Only a scheduled cancellation can be withdrawn');
      await this.audit.record(tx, {
        action: 'subscription.resumed',
        targetType: 'subscription',
        targetId: updated.id,
        tenantId,
        summary: 'Withdrew scheduled cancellation',
      });
      return updated;
    });
  }

  /**
   * The daily pass: ends trials, issues renewal invoices, and walks unpaid gyms through
   * past due -> grace -> suspended. Safe to run any number of times a day.
   */
  async runLifecycle(actor = 'lifecycle job') {
    const config = (await this.settings.all()).billing;
    const now = today();
    const result = { checked: 0, trialsExpired: 0, invoicesIssued: 0, pastDue: 0, grace: 0, suspended: 0, cancelled: 0 };
    const rows = await this.db
      .select()
      .from(subscriptions)
      .innerJoin(tenants, eq(tenants.id, subscriptions.tenantId))
      .where(and(notInArray(subscriptions.state, ['cancelled']), eq(tenants.status, 'active')));

    const issue = async (tenantId: string) => {
      try {
        await this.generateInvoice(tenantId, actor);
        result.invoicesIssued++;
      } catch (error) {
        if (!(error instanceof ConflictException)) throw error; // already issued
      }
    };

    for (const { subscriptions: start } of rows) {
      result.checked++;
      let sub: Subscription = start;
      // A gym several steps behind (the job did not run for a while) is brought fully up to date.
      for (let step = 0; step < 5; step++) {
        let next: Subscription | null = null;
        if (sub.state === 'trialing' && sub.trialEndsOn && now >= sub.trialEndsOn) {
          await issue(sub.tenantId);
          next = await this.db.transaction((tx) =>
            this.transition(tx, sub.tenantId, ['trialing'], 'trial_expired', 'Trial ended', {}, actor),
          );
          if (next) result.trialsExpired++;
        } else if (sub.state === 'trialing' && sub.trialEndsOn && addDays(now, config.renewalLeadDays) >= sub.trialEndsOn) {
          await issue(sub.tenantId);
        } else if (sub.state === 'active' && sub.currentPeriodEnd && now >= sub.currentPeriodEnd) {
          await issue(sub.tenantId);
          next = await this.db.transaction((tx) =>
            this.transition(tx, sub.tenantId, ['active'], 'past_due', 'Period ended without payment', { pastDueSince: sub.currentPeriodEnd }, actor),
          );
          if (next) result.pastDue++;
        } else if (sub.state === 'active' && sub.currentPeriodEnd && addDays(now, config.renewalLeadDays) >= sub.currentPeriodEnd) {
          await issue(sub.tenantId);
        } else if (sub.state === 'past_due' && sub.pastDueSince && now >= addDays(sub.pastDueSince, config.pastDueDays)) {
          const graceEndsOn = addDays(sub.pastDueSince, config.pastDueDays + config.graceDays);
          next = await this.db.transaction((tx) =>
            this.transition(tx, sub.tenantId, ['past_due'], 'grace', 'Still unpaid: access is now read-only', { graceEndsOn }, actor),
          );
          if (next) result.grace++;
        } else if (sub.state === 'grace' && sub.graceEndsOn && now >= sub.graceEndsOn) {
          next = await this.db.transaction((tx) =>
            this.transition(tx, sub.tenantId, ['grace'], 'suspended', 'Grace period ended without payment', {}, actor),
          );
          if (next) result.suspended++;
        } else if (sub.state === 'cancel_scheduled' && sub.currentPeriodEnd && now >= sub.currentPeriodEnd) {
          next = await this.db.transaction((tx) =>
            this.transition(tx, sub.tenantId, ['cancel_scheduled'], 'cancelled', 'Paid period ended', { cancelledAt: new Date() }, actor),
          );
          if (next) result.cancelled++;
        }
        if (!next) break;
        sub = next;
      }
    }
    return result;
  }

  async listInvoices(filter: { status?: 'open' | 'paid' | 'void'; tenantId?: string; limit: number }) {
    return this.db
      .select({ invoice: saasInvoices, gymName: tenants.name })
      .from(saasInvoices)
      .innerJoin(tenants, eq(tenants.id, saasInvoices.tenantId))
      .where(
        and(
          filter.status ? eq(saasInvoices.status, filter.status) : undefined,
          filter.tenantId ? eq(saasInvoices.tenantId, filter.tenantId) : undefined,
        ),
      )
      .orderBy(desc(saasInvoices.createdAt))
      .limit(filter.limit);
  }
}
