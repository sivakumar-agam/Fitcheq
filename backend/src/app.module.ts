import { Module } from '@nestjs/common';
import { APP_GUARD, APP_INTERCEPTOR } from '@nestjs/core';
import { PerfInterceptor } from './common/perf';
import { AuthenticationModule } from '@nestjs/authentication';
import { AuthorizationModule } from '@nestjs/authorization';
import { DrizzleModule } from '@nestjs/drizzle';
import { createObserveModule } from '@nestjs/observe';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { drizzle } from 'drizzle-orm/node-postgres';
import { GymModule } from './gym/gym.module';
import { PlatformModule } from './platform/platform.module';

export const { ObserveModule, ObserveInstrument } = createObserveModule();

function required(name: string): string {
  const value = process.env[name];
  if (!value) throw new Error(`${name} is not set. Add it to backend/.env`);
  return value;
}

/** Rate limits per IP. Registered in its own module so it runs before sign-in is checked. */
@Module({
  imports: [ThrottlerModule.forRoot({ throttlers: [{ ttl: 60_000, limit: 300 }] })],
  providers: [{ provide: APP_GUARD, useClass: ThrottlerGuard }, { provide: APP_INTERCEPTOR, useClass: PerfInterceptor }],
})
class RateLimitModule {}

@Module({
  imports: [
    // Distributed tracing, auto-correlated logs, request/job metrics, error
    // telemetry, alarms, and more — out of the box. Sign up at https://observe.nestjs.com,
    // then run `npx @nestjs/observe link` to write your key pair into .env.
    ObserveModule.forRoot({
      appKey: process.env.OBSERVE_APP_KEY ?? 'YOUR_APP_KEY',
      appSecret: process.env.OBSERVE_APP_SECRET ?? 'YOUR_APP_SECRET',
      serviceId: 'backend',
    }),
    DrizzleModule.forRootAsync({
      useFactory: () => ({
        db: drizzle({
          connection: { connectionString: required('DATABASE_URL'), ssl: { rejectUnauthorized: false }, max: 10, keepAlive: true, idleTimeoutMillis: 300_000, connectionTimeoutMillis: 25_000, statement_timeout: 15_000 },
        }),
      }),
    }),
    RateLimitModule,
    // Every route needs a signed-in platform admin unless it is marked @Public().
    AuthenticationModule.forRootAsync({
      useFactory: () => ({
        accessToken: { key: required('JWT_SECRET'), ttl: '12h', issuer: 'fitcheq-platform' },
        // Admins sign in again after 12 hours; nothing is kept server-side between requests.
        refreshToken: false as const,
      }),
    }),
    // Every route must also declare who may call it (@Can), or it answers 403.
    AuthorizationModule.forRoot(),
    PlatformModule,
    GymModule,
  ],
})
export class AppModule {}
