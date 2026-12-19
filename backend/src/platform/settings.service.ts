import { Injectable } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import type { Database, Executor } from '../db/database';
import { platformSettings } from '../db/schema';
import { SETTINGS_KEYS, settingsSchemas, type Settings, type SettingsKey } from '../common/settings';
import { AuditService } from './audit.service';

@Injectable()
export class SettingsService {
  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly audit: AuditService,
  ) {}

  /** Every setting, with defaults filled in for keys never saved. */
  async all(executor: Executor = this.db): Promise<Settings> {
    const rows = await executor.select().from(platformSettings);
    const stored = new Map(rows.map((r) => [r.key, r.value]));
    const result = {} as Record<SettingsKey, unknown>;
    for (const key of SETTINGS_KEYS) {
      const parsed = settingsSchemas[key].safeParse(stored.get(key) ?? {});
      result[key] = parsed.success ? parsed.data : settingsSchemas[key].parse({});
    }
    return result as Settings;
  }

  async set<K extends SettingsKey>(key: K, value: Settings[K]) {
    await this.db.transaction(async (tx) => {
      await tx
        .insert(platformSettings)
        .values({ key, value })
        .onConflictDoUpdate({ target: platformSettings.key, set: { value, updatedAt: new Date() } });
      await this.audit.record(tx, {
        action: 'settings.updated',
        targetType: 'settings',
        targetId: key,
        summary: `Updated ${key} settings`,
        data: value,
      });
    });
    return this.all();
  }
}
