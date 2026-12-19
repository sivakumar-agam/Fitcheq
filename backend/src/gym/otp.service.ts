import { createHmac, randomInt, timingSafeEqual } from 'node:crypto';
import { Injectable, Logger } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, desc, eq, gt, isNull, sql } from 'drizzle-orm';
import type { Database } from '../db/database';
import { otpCodes, userAssignments, users } from '../db/schema';

/** How a text message leaves the system. Swap the provider without touching the sign-in rules. */
export abstract class SmsSender {
  abstract send(phone: string, message: string): Promise<void>;
}

/**
 * Development sender: writes the message to the server log, and only when OTP_DEV_ECHO=1.
 * Without that flag and without a real provider nothing is sent, and the problem is logged.
 */
@Injectable()
export class DevSmsSender extends SmsSender {
  private readonly log = new Logger('Sms');
  async send(phone: string, message: string) {
    if (process.env.OTP_DEV_ECHO === '1') this.log.warn(`DEV SMS to ${phone}: ${message}`);
    else this.log.error('No SMS provider is configured, so the sign-in code was not sent.');
  }
}

const TTL_MS = 5 * 60_000;
const RESEND_AFTER_MS = 30_000;
const MAX_PER_HOUR = 5;
const MAX_ATTEMPTS = 5;
/**
 * Demo accounts: these four numbers always sign in with this one code, so the apps can be shown without an SMS provider.
 * Set OTP_FIXED_CODE=off to turn it off (do that once real SMS is live).
 */
const FIXED_CODE = process.env.OTP_FIXED_CODE ?? '242629';
const FIXED_PHONES = new Set(['+919000000211', '+919000000012', '+919000000311', '+919000000101']);
const isFixed = (phone: string) => FIXED_CODE !== 'off' && FIXED_PHONES.has(phone);
/** Only these roles sign in with a code. */
export const OTP_ROLES = ['member', 'trainer'] as const;

@Injectable()
export class OtpService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly sms: SmsSender,
  ) {}

  private hash(phone: string, code: string) {
    const key = process.env.JWT_SECRET ?? '';
    return createHmac('sha256', key).update(`${phone}:${code}`).digest('hex');
  }

  /**
   * Sends a code when this number belongs to an active member or trainer. The answer is the same either way,
   * so nobody can use this to find out which numbers are registered.
   */
  async request(phone: string): Promise<void> {
    const [user] = await this.db.select().from(users).where(eq(users.phone, phone));
    if (!user?.active) return;
    const roles = await this.db
      .select({ role: userAssignments.role })
      .from(userAssignments)
      .where(and(eq(userAssignments.userId, user.id), eq(userAssignments.active, true)));
    if (!roles.some((r) => (OTP_ROLES as readonly string[]).includes(r.role))) return;

    const recent = await this.db
      .select({ createdAt: otpCodes.createdAt })
      .from(otpCodes)
      .where(and(eq(otpCodes.phone, phone), gt(otpCodes.createdAt, new Date(Date.now() - 3_600_000))))
      .orderBy(desc(otpCodes.createdAt));
    if (recent.length >= MAX_PER_HOUR) return;
    if (recent[0] && Date.now() - recent[0].createdAt.getTime() < RESEND_AFTER_MS) return;

    // Only the newest code works.
    await this.db.update(otpCodes).set({ consumedAt: new Date() }).where(and(eq(otpCodes.phone, phone), isNull(otpCodes.consumedAt)));
    const code = String(randomInt(100_000, 1_000_000));
    await this.db.insert(otpCodes).values({ phone, codeHash: this.hash(phone, code), expiresAt: new Date(Date.now() + TTL_MS) });
    await this.sms.send(phone, `${code} is your Fitcheq sign-in code. It works for 5 minutes. Do not share it.`);
  }

  /**
   * True when the code is right. A code is single-use and dies after too many wrong tries.
   * keep = true leaves it usable, for a person with several gyms who must pick one and send the code again.
   */
  async verify(phone: string, code: string, keep = false): Promise<boolean> {
    if (isFixed(phone)) {
      const a = Buffer.from(code);
      const b = Buffer.from(FIXED_CODE);
      return a.length === b.length && timingSafeEqual(a, b);
    }
    const [row] = await this.db
      .select()
      .from(otpCodes)
      .where(and(eq(otpCodes.phone, phone), isNull(otpCodes.consumedAt), gt(otpCodes.expiresAt, new Date())))
      .orderBy(desc(otpCodes.createdAt))
      .limit(1);
    if (!row) return false;
    // Count the try first, so parallel guesses cannot beat the limit.
    const [after] = await this.db
      .update(otpCodes)
      .set({ attempts: sql`${otpCodes.attempts} + 1` })
      .where(and(eq(otpCodes.id, row.id), isNull(otpCodes.consumedAt), sql`${otpCodes.attempts} < ${MAX_ATTEMPTS}`))
      .returning({ attempts: otpCodes.attempts });
    if (!after) return false;
    const a = Buffer.from(this.hash(phone, code));
    const b = Buffer.from(row.codeHash);
    const ok = a.length === b.length && timingSafeEqual(a, b);
    if ((ok && !keep) || after.attempts >= MAX_ATTEMPTS) await this.consume(phone);
    return ok;
  }

  /** Burns every open code for this number. Called once sign-in has finished. */
  async consume(phone: string): Promise<void> {
    await this.db.update(otpCodes).set({ consumedAt: new Date() }).where(and(eq(otpCodes.phone, phone), isNull(otpCodes.consumedAt)));
  }
}
