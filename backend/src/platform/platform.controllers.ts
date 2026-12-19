import {
  BadRequestException,
  Body,
  ConflictException,
  Controller,
  Get,
  HttpCode,
  NotFoundException,
  Param,
  Patch,
  Post,
  Put,
  Query,
  UnauthorizedException,
} from '@nestjs/common';
import { CurrentUser, PasswordHasher, Public, TokenService } from '@nestjs/authentication';
import { Can } from '@nestjs/authorization';
import { InjectDrizzle } from '@nestjs/drizzle';
import { Throttle } from '@nestjs/throttler';
import { and, asc, desc, eq, gte, lte, ne, sql } from 'drizzle-orm';
import { z } from 'zod';
import { addDays, today } from '../common/dates';
import { perfReport } from '../common/perf';
import { SETTINGS_KEYS, settingsSchemas, type SettingsKey } from '../common/settings';
import { isUniqueViolation, type Database } from '../db/database';
import {
  appConfigs,
  CYCLE_MONTHS,
  platformAdmins,
  saasInvoices,
  saasPlans,
  subscriptions,
  tenants,
} from '../db/schema';
import { AdminsRepository, PlatformPolicy, type PlatformAdmin } from './auth';
import { AuditService } from './audit.service';
import { BillingService } from './billing.service';
import { GymsService } from './gyms.service';
import * as s from './schemas';
import { SettingsService } from './settings.service';

@Controller('v1/platform/auth')
export class AuthController {
  constructor(
    private readonly admins: AdminsRepository,
    private readonly passwordHasher: PasswordHasher,
    private readonly tokens: TokenService,
  ) {}

  @Public()
  @Throttle({ default: { limit: 8, ttl: 60_000 } })
  @Post('sign-in')
  @HttpCode(200)
  async signIn(@Body({ schema: s.signInSchema }) body: z.infer<typeof s.signInSchema>) {
    const found = await this.admins.findCredentials(body.email);
    // verify() checks a dummy hash when there is no such admin, so timing does not reveal which emails exist.
    const valid = await this.passwordHasher.verify(body.password, found?.passwordHash);
    if (!valid || !found?.active) throw new UnauthorizedException('Invalid email or password');
    if (this.passwordHasher.needsRehash(found.passwordHash)) {
      await this.admins.setPasswordHash(found.admin.id, await this.passwordHasher.hash(body.password));
    }
    await this.admins.touchLogin(found.admin.id);
    const { accessToken, expiresIn } = await this.tokens.issue(found.admin.id, { method: 'password' });
    return { accessToken, expiresIn, admin: found.admin };
  }

  @Get('me')
  @Can(PlatformPolicy, 'read')
  me(@CurrentUser() admin: PlatformAdmin) {
    return admin;
  }

  @Throttle({ default: { limit: 8, ttl: 60_000 } })
  @Post('change-password')
  @HttpCode(204)
  @Can(PlatformPolicy, 'read')
  async changePassword(
    @CurrentUser() admin: PlatformAdmin,
    @Body({ schema: s.changePasswordSchema }) body: z.infer<typeof s.changePasswordSchema>,
  ) {
    const found = await this.admins.findCredentials(admin.email);
    if (!(await this.passwordHasher.verify(body.currentPassword, found?.passwordHash))) {
      throw new BadRequestException('The current password is wrong');
    }
    await this.admins.setPasswordHash(admin.id, await this.passwordHasher.hash(body.newPassword));
  }
}

@Controller('v1/platform/dashboard')
export class DashboardController {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly audit: AuditService,
  ) {}

  /** Response times per route since the server started, and how long the database takes to answer. */
  @Get('perf')
  @Can(PlatformPolicy, 'read')
  async perf() {
    const start = performance.now();
    await this.db.execute(sql`select 1`);
    return { databaseRoundTripMs: Math.round(performance.now() - start), ...perfReport() };
  }

  @Get()
  @Can(PlatformPolicy, 'read')
  async get() {
    const now = today();
    const [gymRows, subs, [money], trialsEnding, pending, recent] = await Promise.all([
      this.db.select({ status: tenants.status, n: sql<number>`count(*)::int` }).from(tenants).groupBy(tenants.status),
      this.db
        .select({ state: subscriptions.state, cycle: subscriptions.cycle, price: subscriptions.cyclePricePaise })
        .from(subscriptions)
        .innerJoin(tenants, eq(tenants.id, subscriptions.tenantId))
        .where(eq(tenants.status, 'active')),
      this.db
        .select({
          openPaise: sql<number>`coalesce(sum(${saasInvoices.totalPaise}) filter (where ${saasInvoices.status} = 'open'), 0)::float8`,
          overduePaise: sql<number>`coalesce(sum(${saasInvoices.totalPaise}) filter (where ${saasInvoices.status} = 'open' and ${saasInvoices.dueOn} < ${now}), 0)::float8`,
          overdueCount: sql<number>`(count(*) filter (where ${saasInvoices.status} = 'open' and ${saasInvoices.dueOn} < ${now}))::int`,
          collected30Paise: sql<number>`coalesce(sum(${saasInvoices.totalPaise}) filter (where ${saasInvoices.status} = 'paid' and ${saasInvoices.paidAt} > now() - interval '30 days'), 0)::float8`,
        })
        .from(saasInvoices),
      this.db
        .select({ id: tenants.id, name: tenants.name, trialEndsOn: subscriptions.trialEndsOn })
        .from(subscriptions)
        .innerJoin(tenants, eq(tenants.id, subscriptions.tenantId))
        .where(
          and(
            eq(tenants.status, 'active'),
            eq(subscriptions.state, 'trialing'),
            gte(subscriptions.trialEndsOn, now),
            lte(subscriptions.trialEndsOn, addDays(now, 7)),
          ),
        )
        .orderBy(asc(subscriptions.trialEndsOn)),
      this.db
        .select({ id: tenants.id, name: tenants.name, city: tenants.city, createdAt: tenants.createdAt })
        .from(tenants)
        .where(eq(tenants.status, 'pending_approval'))
        .orderBy(asc(tenants.createdAt)),
      this.audit.list({ limit: 8 }),
    ]);

    const gyms: Record<string, number> = {};
    for (const row of gymRows) gyms[row.status] = row.n;
    const subscriptionStates: Record<string, number> = {};
    let mrrPaise = 0;
    for (const sub of subs) {
      subscriptionStates[sub.state] = (subscriptionStates[sub.state] ?? 0) + 1;
      // Recurring revenue counts gyms that have paid and not yet lapsed into suspension.
      if (['active', 'past_due', 'grace', 'cancel_scheduled'].includes(sub.state)) {
        mrrPaise += Math.round(sub.price / CYCLE_MONTHS[sub.cycle]);
      }
    }
    return {
      gyms: { total: gymRows.reduce((sum, r) => sum + r.n, 0), byStatus: gyms },
      subscriptionStates,
      mrrPaise,
      ...money,
      trialsEnding,
      pendingApprovals: pending,
      recentActivity: recent.items,
    };
  }
}

@Controller('v1/platform/gyms')
export class GymsController {
  constructor(
    private readonly gyms: GymsService,
    private readonly billing: BillingService,
  ) {}

  @Get()
  @Can(PlatformPolicy, 'read')
  list(@Query({ schema: s.listGymsSchema }) query: z.infer<typeof s.listGymsSchema>) {
    return this.gyms.list(query);
  }

  @Post()
  @Can(PlatformPolicy, 'manageGyms')
  onboard(@Body({ schema: s.onboardGymSchema }) body: s.OnboardGym) {
    return this.gyms.create(body, 'admin');
  }

  @Get(':id')
  @Can(PlatformPolicy, 'read')
  detail(@Param('id', { schema: s.uuid }) id: string) {
    return this.gyms.detail(id);
  }

  @Patch(':id')
  @Can(PlatformPolicy, 'manageGyms')
  update(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.updateGymSchema }) body: z.infer<typeof s.updateGymSchema>) {
    return this.gyms.update(id, body);
  }

  @Post(':id/approve')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageGyms')
  approve(@Param('id', { schema: s.uuid }) id: string) {
    return this.gyms.approve(id);
  }

  @Post(':id/reject')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageGyms')
  reject(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.reasonSchema }) body: { reason: string }) {
    return this.gyms.reject(id, body.reason);
  }

  @Post(':id/suspend')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageGyms')
  suspend(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.reasonSchema }) body: { reason: string }) {
    return this.gyms.suspend(id, body.reason);
  }

  @Post(':id/reactivate')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageGyms')
  reactivate(@Param('id', { schema: s.uuid }) id: string) {
    return this.gyms.reactivate(id);
  }

  @Post(':id/close')
  @HttpCode(200)
  @Can(PlatformPolicy, 'managePlatform')
  close(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.reasonSchema }) body: { reason: string }) {
    return this.gyms.close(id, body.reason);
  }

  @Post(':id/invite')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageGyms')
  reissueInvite(@Param('id', { schema: s.uuid }) id: string) {
    return this.gyms.reissueInvite(id);
  }

  @Post(':id/subscription/change-plan')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  changePlan(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.changePlanSchema }) body: z.infer<typeof s.changePlanSchema>) {
    return this.billing.changePlan(id, body.planId, body.cycle);
  }

  @Post(':id/subscription/extend-trial')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  extendTrial(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.extendTrialSchema }) body: { days: number }) {
    return this.billing.extendTrial(id, body.days);
  }

  @Post(':id/subscription/cancel')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  cancel(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.reasonSchema }) body: { reason: string }) {
    return this.billing.cancel(id, body.reason);
  }

  @Post(':id/subscription/resume')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  resume(@Param('id', { schema: s.uuid }) id: string) {
    return this.billing.resume(id);
  }

  @Post(':id/invoices')
  @Can(PlatformPolicy, 'manageBilling')
  issueInvoice(@Param('id', { schema: s.uuid }) id: string) {
    return this.billing.generateInvoice(id);
  }
}

@Controller('v1/platform')
export class BillingController {
  constructor(private readonly billing: BillingService) {}

  @Get('invoices')
  @Can(PlatformPolicy, 'read')
  async invoices(@Query({ schema: s.listInvoicesSchema }) query: z.infer<typeof s.listInvoicesSchema>) {
    const rows = await this.billing.listInvoices(query);
    return rows.map((r) => ({ ...r.invoice, gymName: r.gymName }));
  }

  @Post('invoices/:id/mark-paid')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  markPaid(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.markPaidSchema }) body: z.infer<typeof s.markPaidSchema>) {
    return this.billing.markPaid(id, body);
  }

  @Post('invoices/:id/void')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  void(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.reasonSchema }) body: { reason: string }) {
    return this.billing.voidInvoice(id, body.reason);
  }

  @Post('billing/run-lifecycle')
  @HttpCode(200)
  @Can(PlatformPolicy, 'manageBilling')
  runLifecycle(@CurrentUser() admin: PlatformAdmin) {
    return this.billing.runLifecycle(admin.name);
  }
}

@Controller('v1/platform/plans')
export class PlansController {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly audit: AuditService,
  ) {}

  @Get()
  @Can(PlatformPolicy, 'read')
  async list() {
    const [plans, usage] = await Promise.all([
      this.db.select().from(saasPlans).orderBy(asc(saasPlans.sortOrder), asc(saasPlans.name)),
      this.db
        .select({ planId: subscriptions.planId, n: sql<number>`count(*)::int` })
        .from(subscriptions)
        .where(ne(subscriptions.state, 'cancelled'))
        .groupBy(subscriptions.planId),
    ]);
    return plans.map((p) => ({ ...p, gymCount: usage.find((u) => u.planId === p.id)?.n ?? 0 }));
  }

  @Post()
  @Can(PlatformPolicy, 'managePlatform')
  async create(@Body({ schema: s.createPlanSchema }) body: z.infer<typeof s.createPlanSchema>) {
    try {
      return await this.db.transaction(async (tx) => {
        const [plan] = await tx.insert(saasPlans).values(body).returning();
        await this.audit.record(tx, { action: 'plan.created', targetType: 'plan', targetId: plan.id, summary: `Created plan ${plan.name}` });
        return plan;
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('A plan with this code already exists');
      throw error;
    }
  }

  /** Price changes apply to new subscriptions and plan changes; existing gyms keep the price they signed up at. */
  @Patch(':id')
  @Can(PlatformPolicy, 'managePlatform')
  update(@Param('id', { schema: s.uuid }) id: string, @Body({ schema: s.updatePlanSchema }) body: z.infer<typeof s.updatePlanSchema>) {
    return this.db.transaction(async (tx) => {
      const [plan] = await tx.update(saasPlans).set({ ...body, updatedAt: new Date() }).where(eq(saasPlans.id, id)).returning();
      if (!plan) throw new NotFoundException('Plan not found');
      await this.audit.record(tx, {
        action: 'plan.updated',
        targetType: 'plan',
        targetId: id,
        summary: `Updated plan ${plan.name}: ${Object.keys(body).join(', ')}`,
        data: body,
      });
      return plan;
    });
  }
}

@Controller('v1/platform')
export class ConfigurationController {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly settings: SettingsService,
    private readonly audit: AuditService,
  ) {}

  @Get('settings')
  @Can(PlatformPolicy, 'read')
  getSettings() {
    return this.settings.all();
  }

  @Put('settings/:key')
  @Can(PlatformPolicy, 'managePlatform')
  setSettings(@Param('key', { schema: z.enum(SETTINGS_KEYS as [SettingsKey, ...SettingsKey[]]) }) key: SettingsKey, @Body() body: unknown) {
    const parsed = settingsSchemas[key].safeParse(body);
    if (!parsed.success) {
      throw new BadRequestException(parsed.error.issues.map((i) => `${i.path.join('.')}: ${i.message}`));
    }
    return this.settings.set(key, parsed.data as never);
  }

  @Get('app-configs')
  @Can(PlatformPolicy, 'read')
  appConfigs() {
    return this.db.select().from(appConfigs).orderBy(asc(appConfigs.app), asc(appConfigs.platform));
  }

  @Put('app-configs/:app/:platform')
  @Can(PlatformPolicy, 'managePlatform')
  setAppConfig(
    @Param('app', { schema: s.appParam }) app: 'member' | 'trainer',
    @Param('platform', { schema: s.platformParam }) platform: 'android' | 'ios',
    @Body({ schema: s.appConfigSchema }) body: z.infer<typeof s.appConfigSchema>,
  ) {
    if (compareVersions(body.minSupportedVersion, body.recommendedVersion) > 0 || compareVersions(body.recommendedVersion, body.latestVersion) > 0) {
      throw new BadRequestException('Versions must be in order: minimum ≤ recommended ≤ latest');
    }
    return this.db.transaction(async (tx) => {
      const [row] = await tx
        .insert(appConfigs)
        .values({ app, platform, ...body })
        .onConflictDoUpdate({ target: [appConfigs.app, appConfigs.platform], set: { ...body, updatedAt: new Date() } })
        .returning();
      await this.audit.record(tx, {
        action: 'app_config.updated',
        targetType: 'app_config',
        targetId: `${app}/${platform}`,
        summary: `Updated ${app} app (${platform}) configuration`,
        data: body,
      });
      return row;
    });
  }

  @Get('audit')
  @Can(PlatformPolicy, 'read')
  auditLog(@Query({ schema: s.auditQuerySchema }) query: z.infer<typeof s.auditQuerySchema>) {
    return this.audit.list(query);
  }
}

@Controller('v1/platform/admins')
export class AdminsController {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly passwordHasher: PasswordHasher,
    private readonly audit: AuditService,
  ) {}

  private readonly columns = {
    id: platformAdmins.id,
    name: platformAdmins.name,
    email: platformAdmins.email,
    role: platformAdmins.role,
    active: platformAdmins.active,
    lastLoginAt: platformAdmins.lastLoginAt,
    createdAt: platformAdmins.createdAt,
  };

  @Get()
  @Can(PlatformPolicy, 'managePlatform')
  list() {
    return this.db.select(this.columns).from(platformAdmins).orderBy(desc(platformAdmins.active), asc(platformAdmins.name));
  }

  @Post()
  @Can(PlatformPolicy, 'managePlatform')
  async create(@Body({ schema: s.createAdminSchema }) body: z.infer<typeof s.createAdminSchema>) {
    const passwordHash = await this.passwordHasher.hash(body.password);
    try {
      return await this.db.transaction(async (tx) => {
        const [admin] = await tx
          .insert(platformAdmins)
          .values({ name: body.name, email: body.email, role: body.role, passwordHash })
          .returning(this.columns);
        await this.audit.record(tx, {
          action: 'admin.created',
          targetType: 'admin',
          targetId: admin.id,
          summary: `Added ${admin.name} as ${admin.role.replace('_', ' ')}`,
        });
        return admin;
      });
    } catch (error) {
      if (isUniqueViolation(error)) throw new ConflictException('An admin with this email already exists');
      throw error;
    }
  }

  @Patch(':id')
  @Can(PlatformPolicy, 'managePlatform')
  async update(
    @CurrentUser() me: PlatformAdmin,
    @Param('id', { schema: s.uuid }) id: string,
    @Body({ schema: s.updateAdminSchema }) body: z.infer<typeof s.updateAdminSchema>,
  ) {
    // Nobody removes their own access: otherwise the last super admin could lock everyone out.
    if (id === me.id && (body.active === false || (body.role && body.role !== 'super_admin'))) {
      throw new ConflictException('You cannot deactivate or demote your own account');
    }
    const { password, ...changes } = body;
    const passwordHash = password ? await this.passwordHasher.hash(password) : undefined;
    return this.db.transaction(async (tx) => {
      const [admin] = await tx
        .update(platformAdmins)
        .set({ ...changes, ...(passwordHash ? { passwordHash } : {}), updatedAt: new Date() })
        .where(eq(platformAdmins.id, id))
        .returning(this.columns);
      if (!admin) throw new NotFoundException('Admin not found');
      await this.audit.record(tx, {
        action: 'admin.updated',
        targetType: 'admin',
        targetId: id,
        summary: `Updated ${admin.name}: ${[...Object.keys(changes), ...(password ? ['password'] : [])].join(', ')}`,
      });
      return admin;
    });
  }
}

export function compareVersions(a: string, b: string): number {
  const x = a.split('.').map(Number);
  const y = b.split('.').map(Number);
  for (let i = 0; i < 3; i++) if (x[i] !== y[i]) return x[i] - y[i];
  return 0;
}
