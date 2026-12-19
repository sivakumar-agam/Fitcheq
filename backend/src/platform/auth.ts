import { Injectable } from '@nestjs/common';
import {
  AuthenticationRegistry,
  JwtBearerProvider,
  type JwtClaims,
} from '@nestjs/authentication';
import { Policy } from '@nestjs/authorization';
import { InjectDrizzle } from '@nestjs/drizzle';
import { eq } from 'drizzle-orm';
import type { Database } from '../db/database';
import { platformAdmins, type PlatformRole } from '../db/schema';
import { AuthenticationError } from '@nestjs/authentication';
import { GymAuthRepository, parseGymSubject, type GymUser } from '../gym/gym-auth';

/** The signed-in platform admin, as the rest of the API sees them. Never carries the password hash. */
export interface PlatformAdmin {
  kind: 'platform';
  id: string;
  email: string;
  name: string;
  role: PlatformRole;
}

declare module '@nestjs/authentication' {
  interface AuthenticationTypes {
    user: PlatformAdmin | GymUser;
    refreshTokens: false;
  }
}

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

@Injectable()
export class AdminsRepository {
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /** An active admin by id, or null. Deactivating an admin ends their access on the next request. */
  async findActiveById(id: string): Promise<PlatformAdmin | null> {
    if (!UUID.test(id)) return null;
    const [row] = await this.db.select().from(platformAdmins).where(eq(platformAdmins.id, id));
    return row?.active ? { kind: 'platform', id: row.id, email: row.email, name: row.name, role: row.role } : null;
  }

  async findCredentials(email: string) {
    const [row] = await this.db.select().from(platformAdmins).where(eq(platformAdmins.email, email.toLowerCase()));
    if (!row) return null;
    const admin: PlatformAdmin = { kind: 'platform', id: row.id, email: row.email, name: row.name, role: row.role };
    return { admin, active: row.active, passwordHash: row.passwordHash };
  }

  async setPasswordHash(id: string, passwordHash: string) {
    await this.db.update(platformAdmins).set({ passwordHash, updatedAt: new Date() }).where(eq(platformAdmins.id, id));
  }

  async touchLogin(id: string) {
    await this.db.update(platformAdmins).set({ lastLoginAt: new Date() }).where(eq(platformAdmins.id, id));
  }
}

/** Verifies the bearer token, then loads the admin on every request so role changes apply at once. */
@Injectable()
export class PlatformJwtAuth extends JwtBearerProvider<PlatformAdmin | GymUser> {
  constructor(
    private readonly admins: AdminsRepository,
    private readonly gym: GymAuthRepository,
    registry: AuthenticationRegistry,
  ) {
    super();
    registry.registerProvider(this);
  }

  /**
   * One provider for every signed-in person: only one provider may answer for a verified token.
   * A subject of "g:<user>:<gym>" is a gym user; any other subject is a platform admin's id.
   */
  async validate({ sub }: JwtClaims) {
    const gym = parseGymSubject(sub);
    if (gym) {
      const user = await this.gym.load(gym[0], gym[1]);
      // A token for a gym that is now suspended, or for someone removed from it, is refused outright.
      if (!user) throw new AuthenticationError('Your access to this gym has ended', { code: 'gym_access_ended' });
      return user;
    }
    return sub ? this.admins.findActiveById(sub) : null;
  }
}

/**
 * What each platform role may do.
 *   super_admin: everything
 *   support:     read everything; onboard and manage gyms; no money, plans, configuration or admins
 *   finance:     read everything; subscriptions, invoices and payments
 */
@Policy()
export class PlatformPolicy {
  // A gym user's token is valid for the API but never for platform routes: check the kind first.
  read(user: PlatformAdmin | GymUser | null) {
    return user?.kind === 'platform';
  }
  manageGyms(user: PlatformAdmin | GymUser | null) {
    return user?.kind === 'platform' && (user.role === 'super_admin' || user.role === 'support');
  }
  manageBilling(user: PlatformAdmin | GymUser | null) {
    return user?.kind === 'platform' && (user.role === 'super_admin' || user.role === 'finance');
  }
  managePlatform(user: PlatformAdmin | GymUser | null) {
    return user?.kind === 'platform' && user.role === 'super_admin';
  }
}
