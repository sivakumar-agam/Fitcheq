import { Injectable } from '@nestjs/common';
import { AuthenticationContext } from '@nestjs/authentication';
import { InjectDrizzle } from '@nestjs/drizzle';
import { and, desc, eq, lt } from 'drizzle-orm';
import type { Database, Executor } from '../db/database';
import { auditLog } from '../db/schema';

export interface AuditEntry {
  action: string;
  targetType: string;
  targetId?: string | null;
  tenantId?: string | null;
  summary: string;
  data?: unknown;
  /** For actions with no signed-in admin (self sign-up, the lifecycle job). */
  actorName?: string;
}

@Injectable()
export class AuditService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly context: AuthenticationContext,
  ) {}

  /** Pass the open transaction so the record commits or rolls back with the change it describes. */
  async record(tx: Executor, entry: AuditEntry) {
    const actor = this.context.user;
    await tx.insert(auditLog).values({
      actorId: actor?.id ?? null,
      actorName: entry.actorName ?? actor?.name ?? 'system',
      action: entry.action,
      targetType: entry.targetType,
      targetId: entry.targetId ?? null,
      tenantId: entry.tenantId ?? null,
      summary: entry.summary,
      data: entry.data ?? null,
    });
  }

  async list(options: { tenantId?: string; before?: Date; limit: number }) {
    const rows = await this.db
      .select()
      .from(auditLog)
      .where(
        and(
          options.tenantId ? eq(auditLog.tenantId, options.tenantId) : undefined,
          options.before ? lt(auditLog.createdAt, options.before) : undefined,
        ),
      )
      .orderBy(desc(auditLog.createdAt))
      .limit(options.limit + 1);
    const items = rows.slice(0, options.limit);
    return { items, nextBefore: rows.length > options.limit ? items[items.length - 1].createdAt : null };
  }
}
