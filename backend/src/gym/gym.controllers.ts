import { BadRequestException, Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Put, Query, UnauthorizedException } from '@nestjs/common';
import { CurrentUser, PasswordHasher, Public, TokenService } from '@nestjs/authentication';
import { Can } from '@nestjs/authorization';
import { Throttle } from '@nestjs/throttler';
import { z } from 'zod';
import { GymAuthRepository, GymPolicy, gymSubject, type GymUser } from './gym-auth';
import { BusinessService } from './business.service';
import { CoachingService } from './coaching.service';
import * as s from './gym.schemas';
import { GymInfoService, PRIVACY_NOTICE } from './gym-info.service';
import { OtpService, OTP_ROLES } from './otp.service';
import { PeopleService } from './people.service';

const id = { schema: s.uuid };
const date = { schema: s.day };

/** Sign-in for gym owners, staff and members: mobile number and password. */
@Controller('v1/auth')
export class GymAuthController {
  constructor(
    private readonly repository: GymAuthRepository,
    private readonly passwordHasher: PasswordHasher,
    private readonly tokens: TokenService,
    private readonly otp: OtpService,
  ) {}

  @Public()
  @Throttle({ default: { limit: 8, ttl: 60_000 } })
  @Post('sign-in')
  @HttpCode(200)
  async signIn(@Body({ schema: s.gymSignInSchema }) body: z.infer<typeof s.gymSignInSchema>) {
    let found: Awaited<ReturnType<GymAuthRepository['findCredentials']>> | null = null;
    if (body.email) {
      // The same email on two accounts is possible (a family sharing one): the password decides which one.
      for (const candidate of await this.repository.findCredentialsByEmail(body.email)) {
        if (await this.passwordHasher.verify(body.password, candidate.passwordHash ?? undefined)) { found = candidate; break; }
      }
    } else if (body.phone) found = await this.repository.findCredentials(body.phone);
    // verify() checks a dummy hash when there is no such person or no password yet: same time, same answer.
    const valid = body.email ? !!found : await this.passwordHasher.verify(body.password, found?.passwordHash ?? undefined);
    if (!valid || !found?.active) throw new UnauthorizedException('Invalid email or password');

    const reachable = [];
    for (const choice of await this.repository.choicesFor(found.id)) {
      if (await this.repository.load(found.id, choice.tenantId)) reachable.push(choice);
    }
    if (!reachable.length) throw new UnauthorizedException('Your access to Fitcheq has ended. Ask your gym.');
    const chosen = body.tenantId ? reachable.find((c) => c.tenantId === body.tenantId) : reachable.length === 1 ? reachable[0] : undefined;
    if (body.tenantId && !chosen) throw new UnauthorizedException('Invalid email or password');
    // Belongs to several gyms: the app asks which one, then signs in again with tenantId.
    if (!chosen) return { choices: reachable };

    const { accessToken, expiresIn } = await this.tokens.issue(gymSubject(found.id, chosen.tenantId), { method: 'password' });
    return { accessToken, expiresIn, gym: { id: chosen.tenantId, name: chosen.gymName }, role: chosen.role };
  }

  /** Members and trainers: ask for a code to be texted to their mobile number. Always answers the same. */
  @Public()
  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  @Post('otp/request')
  @HttpCode(200)
  async otpRequest(@Body({ schema: s.otpRequestSchema }) body: z.infer<typeof s.otpRequestSchema>) {
    await this.otp.request(body.phone);
    return { sent: true, expiresInSeconds: 300, resendAfterSeconds: 30 };
  }

  /** Members and trainers: sign in with the code. Knowing the code proves the phone, so first sign-in needs no invite. */
  @Public()
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @Post('otp/verify')
  @HttpCode(200)
  async otpVerify(@Body({ schema: s.otpVerifySchema }) body: z.infer<typeof s.otpVerifySchema>) {
    const invalid = () => new UnauthorizedException('That code is wrong or has expired. Ask for a new one.');
    if (!(await this.otp.verify(body.phone, body.code, true))) throw invalid();
    const found = await this.repository.findCredentials(body.phone);
    if (!found?.active) throw invalid();

    const reachable = [];
    for (const choice of await this.repository.choicesFor(found.id, { acceptInvites: true })) {
      if (!(OTP_ROLES as readonly string[]).includes(choice.role)) continue;
      if (await this.repository.load(found.id, choice.tenantId)) reachable.push(choice);
    }
    if (!reachable.length) throw new UnauthorizedException('Your access to Fitcheq has ended. Ask your gym.');
    const chosen = body.tenantId ? reachable.find((c) => c.tenantId === body.tenantId) : reachable.length === 1 ? reachable[0] : undefined;
    if (body.tenantId && !chosen) throw invalid();
    if (!chosen) return { choices: reachable };
    await this.otp.consume(body.phone);
    const { accessToken, expiresIn } = await this.tokens.issue(gymSubject(found.id, chosen.tenantId), { method: 'otp' });
    return { accessToken, expiresIn, gym: { id: chosen.tenantId, name: chosen.gymName }, role: chosen.role };
  }

  /** Anyone who has a password can change it. Members and trainers who sign in by code have none. */
  @Post('password')
  @HttpCode(204)
  @Can(GymPolicy, 'anyGymUser')
  async changePassword(@CurrentUser() user: GymUser, @Body({ schema: s.changePasswordSchema }) body: z.infer<typeof s.changePasswordSchema>) {
    const found = await this.repository.findCredentials(user.phone);
    if (!found || !(await this.passwordHasher.verify(body.currentPassword, found.passwordHash ?? undefined))) {
      throw new BadRequestException('The current password is wrong');
    }
    await this.repository.setPassword(found.id, await this.passwordHasher.hash(body.newPassword));
  }

  @Get('me')
  @Can(GymPolicy, 'anyGymUser')
  me(@CurrentUser() user: GymUser) {
    return { id: user.id, name: user.name, phone: user.phone, role: user.role, tenantId: user.tenantId, profileId: user.profileId, access: user.access };
  }
}

@Controller('v1/members')
export class MembersController {
  constructor(
    private readonly people: PeopleService,
    private readonly coaching: CoachingService,
    private readonly business: BusinessService,
  ) {}

  /** The Members page: each member with activity, weights and membership, plus the counts for the filter chips. */
  @Get('directory')
  @Can(GymPolicy, 'viewMembers')
  directory(@CurrentUser() user: GymUser, @Query({ schema: s.directoryQuerySchema }) q: z.infer<typeof s.directoryQuerySchema>) {
    return this.business.directory(user, q);
  }

  @Get()
  @Can(GymPolicy, 'viewMembers')
  list(@CurrentUser() user: GymUser, @Query({ schema: s.listMembersSchema }) q: z.infer<typeof s.listMembersSchema>) {
    return this.people.listMembers(user, q);
  }

  @Post()
  @Can(GymPolicy, 'manageMembers')
  create(@CurrentUser() user: GymUser, @Body({ schema: s.createMemberSchema }) body: s.CreateMember) {
    return this.people.createMember(user, body);
  }

  @Get(':id')
  @Can(GymPolicy, 'viewMembers')
  detail(@CurrentUser() user: GymUser, @Param('id', id) memberId: string) {
    return this.people.memberDetail(user, memberId);
  }

  @Patch(':id')
  @Can(GymPolicy, 'manageMembers')
  update(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.updateMemberSchema }) body: z.infer<typeof s.updateMemberSchema>) {
    return this.people.updateMember(user, memberId, body);
  }

  @Delete(':id')
  @HttpCode(204)
  @Can(GymPolicy, 'manageMembers')
  archive(@CurrentUser() user: GymUser, @Param('id', id) memberId: string) {
    return this.people.archiveMember(user, memberId);
  }

  @Put(':id/login')
  @HttpCode(204)
  @Can(GymPolicy, 'manageMembers')
  login(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: z.object({ enabled: z.boolean() }) }) body: { enabled: boolean }) {
    return this.people.setLogin(user, memberId, body.enabled);
  }

  @Post(':id/invite')
  @HttpCode(200)
  @Can(GymPolicy, 'manageMembers')
  invite(@CurrentUser() user: GymUser, @Param('id', id) memberId: string) {
    return this.people.reissueInvite(user, 'member', memberId);
  }

  @Post(':id/weights')
  @Can(GymPolicy, 'recordWeight')
  weight(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.weightSchema }) body: z.infer<typeof s.weightSchema>) {
    return this.people.addWeight(user, memberId, body);
  }

  @Post(':id/payments')
  @Can(GymPolicy, 'manageFees')
  pay(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.paymentSchema }) body: z.infer<typeof s.paymentSchema>) {
    return this.people.recordPayment(user, memberId, body);
  }

  /* Coaching: the trainer's (or owner's) view of one client's plan and marks. */

  @Get(':id/plan')
  @Can(GymPolicy, 'viewCoaching')
  plan(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Query({ schema: s.rangeSchema }) q: z.infer<typeof s.rangeSchema>) {
    return this.coaching.plan(user, memberId, q);
  }

  @Get(':id/progress')
  @Can(GymPolicy, 'viewCoaching')
  progress(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Query({ schema: s.progressQuerySchema }) q: z.infer<typeof s.progressQuerySchema>) {
    return this.business.progress(user, memberId, q);
  }

  /** Saves a day's meals and workout together. */
  @Put(':id/plan/:date')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  day(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Param('date', date) day: string, @Body({ schema: s.dayPlanSchema }) body: z.infer<typeof s.dayPlanSchema>) {
    return this.coaching.setDay(user, memberId, day, body);
  }

  @Put(':id/plan/:date/meals')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  meals(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Param('date', date) day: string, @Body({ schema: s.mealPlanSchema }) body: z.infer<typeof s.mealPlanSchema>) {
    return this.coaching.setMeals(user, memberId, day, body);
  }

  @Put(':id/plan/:date/workout')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  workout(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Param('date', date) day: string, @Body({ schema: s.workoutPlanSchema }) body: z.infer<typeof s.workoutPlanSchema>) {
    return this.coaching.setWorkout(user, memberId, day, body);
  }

  @Post(':id/plan/copy')
  @HttpCode(200)
  @Can(GymPolicy, 'coach')
  copy(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.copyDaySchema }) body: z.infer<typeof s.copyDaySchema>) {
    return this.coaching.copyDay(user, memberId, body);
  }

  @Post(':id/plan/apply-template')
  @HttpCode(200)
  @Can(GymPolicy, 'coach')
  template(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.applyTemplateSchema }) body: z.infer<typeof s.applyTemplateSchema>) {
    return this.coaching.applyTemplate(user, memberId, body);
  }

  @Put(':id/marks/:date/meals/:slot')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  markMeal(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Param('date', date) day: string, @Param('slot', { schema: s.slotParam }) slot: number, @Body({ schema: s.mealLogSchema }) body: z.infer<typeof s.mealLogSchema>) {
    return this.coaching.markMeal(user, memberId, day, slot, body.status);
  }

  @Put(':id/marks/:date/workout')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  markWorkout(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Param('date', date) day: string, @Body({ schema: s.workoutLogSchema }) body: z.infer<typeof s.workoutLogSchema>) {
    return this.coaching.markWorkout(user, memberId, day, body.status);
  }

  @Put(':id/goal')
  @Can(GymPolicy, 'coach')
  goal(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.coachGoalSchema }) body: z.infer<typeof s.coachGoalSchema>) {
    return this.people.setGoalWeights(user, memberId, body);
  }

  @Post(':id/reminders')
  @Can(GymPolicy, 'coach')
  remind(@CurrentUser() user: GymUser, @Param('id', id) memberId: string, @Body({ schema: s.reminderSchema }) body: z.infer<typeof s.reminderSchema>) {
    return this.coaching.remind(user, memberId, body.message, body.topic);
  }
}

@Controller('v1')
export class GymAdminController {
  constructor(
    private readonly people: PeopleService,
    private readonly coaching: CoachingService,
    private readonly business: BusinessService,
  ) {}

  @Get('staff')
  @Can(GymPolicy, 'viewStaffList')
  staff(@CurrentUser() user: GymUser) {
    return this.people.listStaff(user);
  }

  @Post('staff')
  @Can(GymPolicy, 'manageStaff')
  addStaff(@CurrentUser() user: GymUser, @Body({ schema: s.createStaffSchema }) body: z.infer<typeof s.createStaffSchema>) {
    return this.people.createStaff(user, body);
  }

  @Patch('staff/:id')
  @Can(GymPolicy, 'manageStaff')
  updateStaff(@CurrentUser() user: GymUser, @Param('id', id) staffId: string, @Body({ schema: s.updateStaffSchema }) body: z.infer<typeof s.updateStaffSchema>) {
    return this.people.updateStaff(user, staffId, body);
  }

  @Post('staff/:id/invite')
  @HttpCode(200)
  @Can(GymPolicy, 'manageStaff')
  staffInvite(@CurrentUser() user: GymUser, @Param('id', id) staffId: string) {
    return this.people.reissueInvite(user, 'staff', staffId);
  }

  @Get('fee-plans')
  @Can(GymPolicy, 'viewFees')
  feePlans(@CurrentUser() user: GymUser) {
    return this.people.listFeePlans(user);
  }

  @Post('fee-plans')
  @Can(GymPolicy, 'manageStaff')
  addFeePlan(@CurrentUser() user: GymUser, @Body({ schema: s.feePlanSchema }) body: z.infer<typeof s.feePlanSchema>) {
    return this.people.createFeePlan(user, body);
  }

  @Patch('fee-plans/:id')
  @Can(GymPolicy, 'manageStaff')
  updateFeePlan(@CurrentUser() user: GymUser, @Param('id', id) planId: string, @Body({ schema: s.updateFeePlanSchema }) body: z.infer<typeof s.updateFeePlanSchema>) {
    return this.people.updateFeePlan(user, planId, body);
  }

  @Delete('fee-plans/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'manageStaff')
  deleteFeePlan(@CurrentUser() user: GymUser, @Param('id', id) planId: string) {
    return this.people.deleteFeePlan(user, planId);
  }

  @Patch('library/workouts/:id')
  @Can(GymPolicy, 'coach')
  updateWorkout(@CurrentUser() user: GymUser, @Param('id', id) workoutId: string, @Body({ schema: s.updateLibraryWorkoutSchema }) body: z.infer<typeof s.updateLibraryWorkoutSchema>) {
    return this.coaching.updateWorkout(user, workoutId, body);
  }

  @Patch('library/diet-templates/:id')
  @Can(GymPolicy, 'coach')
  updateDietTemplate(@CurrentUser() user: GymUser, @Param('id', id) templateId: string, @Body({ schema: s.updateDietTemplateSchema }) body: z.infer<typeof s.updateDietTemplateSchema>) {
    return this.coaching.updateDietTemplate(user, templateId, body);
  }

  @Get('library')
  @Can(GymPolicy, 'viewCoaching')
  library(@CurrentUser() user: GymUser) {
    return this.coaching.listLibrary(user);
  }

  @Post('library/workouts')
  @Can(GymPolicy, 'coach')
  addWorkout(@CurrentUser() user: GymUser, @Body({ schema: s.libraryWorkoutSchema }) body: z.infer<typeof s.libraryWorkoutSchema>) {
    return this.coaching.createWorkout(user, body);
  }

  @Delete('library/workouts/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  deleteWorkout(@CurrentUser() user: GymUser, @Param('id', id) workoutId: string) {
    return this.coaching.deleteWorkout(user, workoutId);
  }

  /* Weekly diet templates: a day-by-day plan for each of the two diets. The same rows as /library/diet-templates. */

  @Get('library/diet-plans')
  @Can(GymPolicy, 'viewCoaching')
  dietPlans(@CurrentUser() user: GymUser) {
    return this.coaching.listDietPlans(user);
  }

  @Post('library/diet-plans')
  @Can(GymPolicy, 'coach')
  addDietPlan(@CurrentUser() user: GymUser, @Body({ schema: s.dietPlanSchema }) body: z.infer<typeof s.dietPlanSchema>) {
    return this.coaching.createDietPlan(user, body);
  }

  @Patch('library/diet-plans/:id')
  @Can(GymPolicy, 'coach')
  updateDietPlan(@CurrentUser() user: GymUser, @Param('id', id) planId: string, @Body({ schema: s.updateDietPlanSchema }) body: z.infer<typeof s.updateDietPlanSchema>) {
    return this.coaching.updateDietPlan(user, planId, body);
  }

  /* Week templates: which library workout falls on which weekday. */

  @Get('library/workout-weeks')
  @Can(GymPolicy, 'viewCoaching')
  workoutWeeks(@CurrentUser() user: GymUser) {
    return this.coaching.listWorkoutWeeks(user);
  }

  @Post('library/workout-weeks')
  @Can(GymPolicy, 'coach')
  addWorkoutWeek(@CurrentUser() user: GymUser, @Body({ schema: s.workoutWeekSchema }) body: z.infer<typeof s.workoutWeekSchema>) {
    return this.coaching.createWorkoutWeek(user, body);
  }

  @Patch('library/workout-weeks/:id')
  @Can(GymPolicy, 'coach')
  updateWorkoutWeek(@CurrentUser() user: GymUser, @Param('id', id) weekId: string, @Body({ schema: s.updateWorkoutWeekSchema }) body: z.infer<typeof s.updateWorkoutWeekSchema>) {
    return this.coaching.updateWorkoutWeek(user, weekId, body);
  }

  @Delete('library/workout-weeks/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  deleteWorkoutWeek(@CurrentUser() user: GymUser, @Param('id', id) weekId: string) {
    return this.coaching.deleteWorkoutWeek(user, weekId);
  }

  @Post('library/diet-templates')
  @Can(GymPolicy, 'coach')
  addTemplate(@CurrentUser() user: GymUser, @Body({ schema: s.dietTemplateSchema }) body: z.infer<typeof s.dietTemplateSchema>) {
    return this.coaching.createDietTemplate(user, body);
  }

  @Delete('library/diet-templates/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'coach')
  deleteTemplate(@CurrentUser() user: GymUser, @Param('id', id) templateId: string) {
    return this.coaching.deleteDietTemplate(user, templateId);
  }

  @Get('coaching/clients')
  @Can(GymPolicy, 'viewCoaching')
  clients(@CurrentUser() user: GymUser, @Query({ schema: s.clientsQuerySchema }) q: z.infer<typeof s.clientsQuerySchema>) {
    return this.coaching.clientPerformance(user, q);
  }

  @Get('coaching/trainers')
  @Can(GymPolicy, 'viewCoaching')
  trainers(@CurrentUser() user: GymUser, @Query({ schema: s.periodSchema }) q: z.infer<typeof s.periodSchema>) {
    return this.coaching.trainerPerformance(user, q);
  }

  @Get('coaching/today')
  @Can(GymPolicy, 'viewCoaching')
  coachingToday(@CurrentUser() user: GymUser) {
    return this.coaching.trainerToday(user);
  }

  /** Everything the Business page shows, in one call. */
  @Get('reports/business')
  @Can(GymPolicy, 'viewReports')
  businessPage(@CurrentUser() user: GymUser) {
    return this.business.business(user);
  }

  @Get('reports/overview')
  @Can(GymPolicy, 'viewReports')
  overview(@CurrentUser() user: GymUser) {
    return this.coaching.overview(user);
  }
}

/** What a member's own app calls. Every route acts on the signed-in member and nobody else. */
@Controller('v1/me')
export class MemberSelfController {
  constructor(
    private readonly people: PeopleService,
    private readonly coaching: CoachingService,
  ) {}

  @Get('today')
  @Can(GymPolicy, 'memberRead')
  today(@CurrentUser() user: GymUser) {
    return this.coaching.memberToday(user);
  }

  @Get('profile')
  @Can(GymPolicy, 'memberRead')
  profile(@CurrentUser() user: GymUser) {
    return this.people.memberDetail(user, user.profileId!);
  }

  @Get('plan')
  @Can(GymPolicy, 'memberRead')
  plan(@CurrentUser() user: GymUser, @Query({ schema: s.rangeSchema }) q: z.infer<typeof s.rangeSchema>) {
    return this.coaching.plan(user, user.profileId!, q);
  }

  @Put('marks/:date/meals/:slot')
  @HttpCode(204)
  @Can(GymPolicy, 'memberWrite')
  markMeal(@CurrentUser() user: GymUser, @Param('date', date) day: string, @Param('slot', { schema: s.slotParam }) slot: number, @Body({ schema: s.mealLogSchema }) body: z.infer<typeof s.mealLogSchema>) {
    return this.coaching.markMeal(user, user.profileId!, day, slot, body.status);
  }

  @Put('marks/:date/workout')
  @HttpCode(204)
  @Can(GymPolicy, 'memberWrite')
  markWorkout(@CurrentUser() user: GymUser, @Param('date', date) day: string, @Body({ schema: s.workoutLogSchema }) body: z.infer<typeof s.workoutLogSchema>) {
    return this.coaching.markWorkout(user, user.profileId!, day, body.status);
  }

  @Patch('profile')
  @Can(GymPolicy, 'memberWrite')
  updateProfile(@CurrentUser() user: GymUser, @Body({ schema: s.ownProfileSchema }) body: z.infer<typeof s.ownProfileSchema>) {
    return this.people.updateOwnProfile(user, body);
  }

  @Post('consent')
  @Can(GymPolicy, 'memberWrite')
  consent(@CurrentUser() user: GymUser, @Body({ schema: s.consentSchema }) body: z.infer<typeof s.consentSchema>) {
    return this.people.acceptConsent(user, body.version);
  }

  @Get('reminders')
  @Can(GymPolicy, 'memberRead')
  reminders(@CurrentUser() user: GymUser) {
    return this.coaching.ownReminders(user);
  }

  @Post('weights')
  @Can(GymPolicy, 'memberWrite')
  weight(@CurrentUser() user: GymUser, @Body({ schema: s.weightSchema }) body: z.infer<typeof s.weightSchema>) {
    return this.people.addWeight(user, user.profileId!, body);
  }
}


/** Gym details, facilities, messages and events, and account-deletion requests. Everyone at the gym reads; owners and admins write. */
@Controller('v1')
export class GymInfoController {
  constructor(private readonly info: GymInfoService) {}

  @Get('privacy-notice')
  @Can(GymPolicy, 'anyGymUser')
  privacy() {
    return PRIVACY_NOTICE;
  }

  @Get('gym')
  @Can(GymPolicy, 'anyGymUser')
  gym(@CurrentUser() user: GymUser) {
    return this.info.gym(user);
  }

  @Put('gym')
  @Can(GymPolicy, 'manageStaff')
  updateGym(@CurrentUser() user: GymUser, @Body({ schema: s.gymProfileSchema }) body: z.infer<typeof s.gymProfileSchema>) {
    return this.info.updateGym(user, body);
  }

  /** The fixed lists and wording the console uses (meal slots, focuses, categories, payment methods, score weights). */
  @Get('meta')
  @Can(GymPolicy, 'anyGymUser')
  meta() {
    return this.info.meta();
  }

  /** The signed-in staff member's own workspace profile: name, job title, contact email, mobile. */
  @Get('account/profile')
  @Can(GymPolicy, 'ownProfile')
  accountProfile(@CurrentUser() user: GymUser) {
    return this.info.accountProfile(user);
  }

  @Patch('account/profile')
  @Can(GymPolicy, 'ownProfileWrite')
  updateAccountProfile(@CurrentUser() user: GymUser, @Body({ schema: s.accountProfileSchema }) body: z.infer<typeof s.accountProfileSchema>) {
    return this.info.updateAccountProfile(user, body);
  }

  @Get('facilities/summary')
  @Can(GymPolicy, 'anyGymUser')
  facilitySummary(@CurrentUser() user: GymUser) {
    return this.info.facilitySummary(user);
  }

  @Get('facilities')
  @Can(GymPolicy, 'anyGymUser')
  facilities(@CurrentUser() user: GymUser) {
    return this.info.listFacilities(user);
  }

  @Post('facilities')
  @Can(GymPolicy, 'manageStaff')
  addFacility(@CurrentUser() user: GymUser, @Body({ schema: s.facilitySchema }) body: z.infer<typeof s.facilitySchema>) {
    return this.info.addFacility(user, body);
  }

  @Patch('facilities/:id')
  @Can(GymPolicy, 'manageStaff')
  updateFacility(@CurrentUser() user: GymUser, @Param('id', id) facilityId: string, @Body({ schema: s.updateFacilitySchema }) body: z.infer<typeof s.updateFacilitySchema>) {
    return this.info.updateFacility(user, facilityId, body);
  }

  @Delete('facilities/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'manageStaff')
  deleteFacility(@CurrentUser() user: GymUser, @Param('id', id) facilityId: string) {
    return this.info.deleteFacility(user, facilityId);
  }

  @Get('posts')
  @Can(GymPolicy, 'anyGymUser')
  posts(@CurrentUser() user: GymUser, @Query({ schema: s.postsQuerySchema }) q: z.infer<typeof s.postsQuerySchema>) {
    return this.info.listPosts(user, q.kind);
  }

  @Post('posts')
  @Can(GymPolicy, 'manageStaff')
  addPost(@CurrentUser() user: GymUser, @Body({ schema: s.postSchema }) body: z.infer<typeof s.postSchema>) {
    return this.info.addPost(user, body);
  }

  @Delete('posts/:id')
  @HttpCode(204)
  @Can(GymPolicy, 'manageStaff')
  deletePost(@CurrentUser() user: GymUser, @Param('id', id) postId: string) {
    return this.info.deletePost(user, postId);
  }

  @Post('account/deletion-request')
  @Can(GymPolicy, 'anyGymUser')
  requestDeletion(@CurrentUser() user: GymUser, @Body({ schema: s.deletionRequestSchema }) body: z.infer<typeof s.deletionRequestSchema>) {
    return this.info.requestDeletion(user, body.reason);
  }

  @Get('deletion-requests')
  @Can(GymPolicy, 'manageStaff')
  deletionRequests(@CurrentUser() user: GymUser) {
    return this.info.listDeletionRequests(user);
  }

  @Patch('deletion-requests/:id')
  @Can(GymPolicy, 'manageStaff')
  resolveDeletion(@CurrentUser() user: GymUser, @Param('id', id) requestId: string, @Body({ schema: s.resolveDeletionSchema }) body: z.infer<typeof s.resolveDeletionSchema>) {
    return this.info.resolveDeletion(user, requestId, body.status);
  }
}
