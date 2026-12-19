import { Body, Controller, ForbiddenException, Get, HttpCode, NotFoundException, Post, Query } from '@nestjs/common';
import { Public } from '@nestjs/authentication';
import { InjectDrizzle } from '@nestjs/drizzle';
import { Throttle } from '@nestjs/throttler';
import { and, asc, eq } from 'drizzle-orm';
import { z } from 'zod';
import type { Database } from '../db/database';
import { appConfigs, saasPlans } from '../db/schema';
import { GymsService } from '../platform/gyms.service';
import { compareVersions } from '../platform/platform.controllers';
import * as s from '../platform/schemas';
import { SettingsService } from '../platform/settings.service';

/** Routes that need no sign-in: the pricing page, gym sign-up, invite acceptance, and the mobile apps' start-up check. */
@Public()
@Controller('v1')
export class PublicController {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly gyms: GymsService,
    private readonly settings: SettingsService,
  ) {}

  @Get('public/plans')
  async plans() {
    const [plans, settings] = await Promise.all([
      this.db
        .select({
          code: saasPlans.code,
          name: saasPlans.name,
          description: saasPlans.description,
          monthlyPricePaise: saasPlans.monthlyPricePaise,
          setupFeePaise: saasPlans.setupFeePaise,
          cycleDiscounts: saasPlans.cycleDiscounts,
          trialDays: saasPlans.trialDays,
          maxMembers: saasPlans.maxMembers,
          maxBranches: saasPlans.maxBranches,
          maxStaff: saasPlans.maxStaff,
          features: saasPlans.features,
        })
        .from(saasPlans)
        .where(and(eq(saasPlans.status, 'live'), eq(saasPlans.isPublic, true)))
        .orderBy(asc(saasPlans.sortOrder)),
      this.settings.all(),
    ]);
    return { plans, gstPercent: settings.billing.gstPercent, signupEnabled: settings.onboarding.selfSignupEnabled };
  }

  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  @Post('public/signup')
  async signup(@Body({ schema: s.signupSchema }) body: z.infer<typeof s.signupSchema>) {
    const { onboarding } = await this.settings.all();
    if (!onboarding.selfSignupEnabled) throw new ForbiddenException('Sign-up is closed at the moment');
    const [plan] = await this.db
      .select({ id: saasPlans.id })
      .from(saasPlans)
      .where(and(eq(saasPlans.code, body.planCode ?? onboarding.defaultPlanCode), eq(saasPlans.status, 'live'), eq(saasPlans.isPublic, true)));
    if (!plan) throw new NotFoundException('That plan is not available');
    const { tenant } = await this.gyms.create(
      {
        gym: { name: body.gymName, city: body.city, phone: body.phone, email: body.email },
        owner: { name: body.ownerName, phone: body.phone, email: body.email },
        planId: plan.id,
        cycle: 'monthly',
      },
      'self_signup',
    );
    // The invite link is never returned here: it reaches the owner through the platform team.
    return { status: tenant.status };
  }

  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @Post('public/invites/accept')
  @HttpCode(200)
  acceptInvite(@Body({ schema: s.acceptInviteSchema }) body: z.infer<typeof s.acceptInviteSchema>) {
    return this.gyms.acceptInvite(body.token, body.password);
  }

  /** Called by each mobile app at start-up to learn whether it must update or wait. */
  @Get('app-config')
  async appConfig(@Query({ schema: s.appConfigQuerySchema }) query: z.infer<typeof s.appConfigQuerySchema>) {
    const [config] = await this.db
      .select()
      .from(appConfigs)
      .where(and(eq(appConfigs.app, query.app), eq(appConfigs.platform, query.platform)));
    if (!config) throw new NotFoundException('No configuration for this app');
    let action: 'none' | 'optional_update' | 'force_update' | 'maintenance' = 'none';
    if (config.maintenanceEnabled) action = 'maintenance';
    else if (query.version && compareVersions(query.version, config.minSupportedVersion) < 0) action = 'force_update';
    else if (query.version && compareVersions(query.version, config.recommendedVersion) < 0) action = 'optional_update';
    const { features } = await this.settings.all();
    return {
      action,
      message: action === 'maintenance' ? config.maintenanceMessage : action === 'none' ? '' : config.updateMessage,
      latestVersion: config.latestVersion,
      minSupportedVersion: config.minSupportedVersion,
      storeUrl: config.storeUrl,
      releaseNotes: config.releaseNotes,
      features,
    };
  }
}
