import { Injectable } from '@nestjs/common';
import { Policy } from '@nestjs/authorization';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, eq, inArray, isNotNull, isNull, sql } from 'drizzle-orm';
import type { Database } from '../db/database';
import { tenants, userAssignments, users, type GymRole } from '../db/schema';
import { accessLevel } from '../platform/billing.service';
import type { PlatformAdmin } from '../platform/auth';

/** Highest first: someone who is both owner and member acts as owner. */
const ROLE_ORDER: GymRole[] = ['owner', 'admin', 'accountant', 'receptionist', 'trainer', 'member'];

/** A person signed in to one gym. Role and access are reloaded from the database on every request. */
export interface GymUser {
  kind: 'gym';
  id: string; // users.id
  tenantId: string;
  role: GymRole;
  name: string;
  phone: string;
  /** Own staff or member record, for trainers and members. */
  profileId: string | null;
  /** 'read_only' while the gym is in grace: reads work, writes are refused. */
  access: 'full' | 'read_only';
}

/** Gym tokens carry "g:<userId>:<tenantId>" as their subject, so they can never match a platform admin. */
export const gymSubject = (userId: string, tenantId: string) => `g:${userId}:${tenantId}`;

const UUID = '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}';
const SUBJECT = new RegExp(`^g:(${UUID}):(${UUID})$`, 'i');

@Injectable()
export class GymAuthRepository {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** Every gym this phone number has an accepted, active assignment at, with the best role per gym. */
  async findCredentials(phone: string) {
    const [user] = await this.db.select().from(users).where(eq(users.phone, phone));
    return user ?? null;
  }

  /** Everyone with this email (case-insensitive) who has a password. The caller checks the password against each. */
  findCredentialsByEmail(email: string) {
    return this.db.select().from(users).where(and(sql`lower(${users.email}) = ${email.toLowerCase()}`, isNotNull(users.passwordHash)));
  }

  /**
   * acceptInvites: the person just proved they own this phone with a one-time code, so a pending member or
   * trainer invite counts as accepted.
   */
  async setPassword(userId: string, passwordHash: string) {
    await this.db.update(users).set({ passwordHash, updatedAt: new Date() }).where(eq(users.id, userId));
  }

  async choicesFor(userId: string, options: { acceptInvites?: boolean } = {}) {
    if (options.acceptInvites) {
      await this.db
        .update(userAssignments)
        .set({ acceptedAt: new Date(), inviteTokenHash: null, inviteExpiresAt: null })
        .where(
          and(
            eq(userAssignments.userId, userId),
            eq(userAssignments.active, true),
            isNull(userAssignments.acceptedAt),
            inArray(userAssignments.role, ['member', 'trainer']),
          ),
        );
    }
    const rows = await this.db
      .select({ tenantId: tenants.id, gymName: tenants.name, role: userAssignments.role, status: tenants.status })
      .from(userAssignments)
      .innerJoin(tenants, eq(tenants.id, userAssignments.tenantId))
      .where(and(eq(userAssignments.userId, userId), eq(userAssignments.active, true), isNotNull(userAssignments.acceptedAt)));
    const best = new Map<string, { tenantId: string; gymName: string; role: GymRole }>();
    for (const r of rows) {
      if (r.status !== 'active') continue;
      const have = best.get(r.tenantId);
      if (!have || ROLE_ORDER.indexOf(r.role) < ROLE_ORDER.indexOf(have.role)) best.set(r.tenantId, r);
    }
    return [...best.values()];
  }

  /**
   * Who is calling, checked on every request. One query (the database is a network hop away), and the
   * answer is kept for a few seconds. Any change made through this server clears it (see PerfInterceptor),
   * so switching a login off or suspending a gym takes effect on the next request.
   */
  async load(userId: string, tenantId: string): Promise<GymUser | null> {
    const key = `${userId}:${tenantId}`;
    const hit = authCache.get(key);
    if (hit && hit.until > Date.now()) return hit.user;
    const user = await this.loadFresh(userId, tenantId);
    if (authCache.size > 5000) authCache.clear();
    authCache.set(key, { user, until: Date.now() + AUTH_TTL_MS });
    return user;
  }

  private async loadFresh(userId: string, tenantId: string): Promise<GymUser | null> {
    const result = await this.db.execute<{
      status: string; state: string | null; name: string; phone: string; active: boolean; roles: string[] | null;
      member_id: string | null; member_name: string | null; member_status: string | null;
      staff_id: string | null; staff_name: string | null; staff_active: boolean | null;
    }>(sql`
      select t.status, sub.state, u.name, u.phone, u.active,
        (select array_agg(a.role) from fitcheq.user_assignments a where a.user_id = u.id and a.tenant_id = t.id and a.active) as roles,
        m.id as member_id, m.name as member_name, m.status as member_status,
        st.id as staff_id, st.name as staff_name, st.active as staff_active
      from fitcheq.tenants t
      join fitcheq.users u on u.id = ${userId}
      left join fitcheq.subscriptions sub on sub.tenant_id = t.id
      left join fitcheq.members m on m.tenant_id = t.id and m.user_id = u.id
      left join fitcheq.staff st on st.tenant_id = t.id and st.user_id = u.id
      where t.id = ${tenantId}
      limit 1`);
    const row = result.rows[0];
    if (!row) return null;
    const level = accessLevel(row.status as never, row.state as never);
    if (level === 'blocked' || !row.active) return null;
    const role = ROLE_ORDER.find((r) => (row.roles ?? []).includes(r));
    if (!role) return null;

    let profileId: string | null = null;
    let name = row.name;
    if (role === 'member') {
      if (!row.member_id || row.member_status === 'archived') return null;
      profileId = row.member_id;
      name = row.member_name ?? name;
    } else if (role !== 'owner') {
      if (!row.staff_id || !row.staff_active) return null;
      profileId = row.staff_id;
      name = row.staff_name ?? name;
    }
    return { kind: 'gym', id: userId, tenantId, role, name, phone: row.phone, profileId, access: level };
  }
}

const AUTH_TTL_MS = 15_000;
const authCache = new Map<string, { user: GymUser | null; until: number }>();
/** Called after any change, so lock-outs are never served from memory. */
export function clearAuthCache() {
  authCache.clear();
}

/** Returns [userId, tenantId] for a gym token subject, or null for anything else (a platform admin's id). */
export function parseGymSubject(sub: string | undefined): [string, string] | null {
  const match = sub ? SUBJECT.exec(sub) : null;
  return match ? [match[1], match[2]] : null;
}

const STAFF: GymRole[] = ['owner', 'admin', 'accountant', 'receptionist', 'trainer'];
const is = (user: PlatformAdmin | GymUser | null, roles: GymRole[], write = false): user is GymUser =>
  user?.kind === 'gym' && roles.includes(user.role) && (!write || user.access === 'full');

/**
 * What each gym role may do. A gym in grace (read-only) can still read but nothing can be written.
 *   owner, admin  everything at the gym
 *   receptionist  members and payments
 *   accountant    fees and payments, reports
 *   trainer       plans, tracking and follow-up for their own clients
 *   member        their own plan, marks and weight
 */
@Policy()
export class GymPolicy {
  viewMembers(user: PlatformAdmin | GymUser | null) {
    return is(user, STAFF);
  }
  manageMembers(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'receptionist'], true);
  }
  manageStaff(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin'], true);
  }
  recordWeight(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'receptionist', 'trainer'], true);
  }
  viewFees(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'accountant', 'receptionist']);
  }
  manageFees(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'accountant', 'receptionist'], true);
  }
  coach(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'trainer'], true);
  }
  viewCoaching(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'trainer']);
  }
  viewReports(user: PlatformAdmin | GymUser | null) {
    return is(user, ['owner', 'admin', 'accountant']);
  }
  viewStaffList(user: PlatformAdmin | GymUser | null) {
    return is(user, STAFF);
  }
  memberRead(user: PlatformAdmin | GymUser | null) {
    return is(user, ['member']);
  }
  memberWrite(user: PlatformAdmin | GymUser | null) {
    return is(user, ['member'], true);
  }
  /** The 'My profile' page: everyone on the staff side (owner, admin, accountant, receptionist, trainer). */
  ownProfile(user: PlatformAdmin | GymUser | null) {
    return is(user, STAFF);
  }
  ownProfileWrite(user: PlatformAdmin | GymUser | null) {
    return is(user, STAFF, true);
  }
  anyGymUser(user: PlatformAdmin | GymUser | null) {
    return user?.kind === 'gym';
  }
}
