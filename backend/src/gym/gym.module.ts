import { Module } from '@nestjs/common';
import { PlatformModule } from '../platform/platform.module';
import { BusinessService } from './business.service';
import { CoachingService } from './coaching.service';
import { GymPolicy } from './gym-auth';
import { GymAdminController, GymAuthController, GymInfoController, MemberSelfController, MembersController } from './gym.controllers';
import { GymInfoService } from './gym-info.service';
import { DevSmsSender, OtpService, SmsSender } from './otp.service';
import { PeopleService } from './people.service';
import { TenantDb } from './tenant-db';

@Module({
  imports: [PlatformModule],
  controllers: [GymAuthController, MembersController, GymAdminController, MemberSelfController, GymInfoController],
  providers: [GymPolicy, TenantDb, PeopleService, CoachingService, BusinessService, GymInfoService, OtpService, { provide: SmsSender, useClass: DevSmsSender }],
})
export class GymModule {}
