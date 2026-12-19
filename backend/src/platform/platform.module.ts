import { Module } from '@nestjs/common';
import { LegalController } from '../public/legal';
import { PublicController } from '../public/public.controller';
import { GymAuthRepository } from '../gym/gym-auth';
import { AdminsRepository, PlatformJwtAuth, PlatformPolicy } from './auth';
import { AuditService } from './audit.service';
import { BillingService } from './billing.service';
import { GymsService } from './gyms.service';
import {
  AdminsController,
  AuthController,
  BillingController,
  ConfigurationController,
  DashboardController,
  GymsController,
  PlansController,
} from './platform.controllers';
import { SettingsService } from './settings.service';

@Module({
  controllers: [
    AuthController,
    DashboardController,
    GymsController,
    BillingController,
    PlansController,
    ConfigurationController,
    AdminsController,
    PublicController,
    LegalController,
  ],
  exports: [SettingsService, GymAuthRepository],
  providers: [GymAuthRepository, AdminsRepository, PlatformJwtAuth, PlatformPolicy, AuditService, SettingsService, BillingService, GymsService],
})
export class PlatformModule {}
