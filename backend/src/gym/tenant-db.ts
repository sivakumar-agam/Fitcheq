import { Injectable, type OnApplicationBootstrap, type OnModuleDestroy } from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { drizzle } from 'drizzle-orm/node-postgres';
import type { Pool, PoolClient } from 'pg';
import type { Database } from '../db/database';
import type { GymUser } from './gym-auth';

type Tx = Database;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * The only way gym code reaches the database. Each call is one transaction that switches to the
 * `fitcheq_app` role and names the gym; row-level security then hides every other gym's rows.
 * Both settings are transaction-local, which is what makes this safe behind a connection pooler.
 *
 * The database is a network hop away, so round trips are what cost time. BEGIN and both settings
 * go out as one statement batch: one round trip instead of three.
 */
@Injectable()
export class TenantDb implements OnApplicationBootstrap, OnModuleDestroy {
  private keepWarm?: ReturnType<typeof setInterval>;
  constructor(@InjectDrizzle() private readonly db: Database) {}

  /**
   * Opening a connection to the remote database costs about 3 s (TLS plus login) and the pooler
   * serves new ones one at a time, so a cold dashboard load took 8-10 s or timed out. Hold a handful
   * of connections open (created one after another in the background) and check them every minute so
   * the first request after a quiet spell is as fast as the next.
   */
  onApplicationBootstrap() {
    const keep = Number(process.env.DB_WARM_CONNECTIONS ?? 6);
    let running = false;
    const warm = async () => {
      if (running) return;
      running = true;
      const pool = (this.db as unknown as { $client: Pool }).$client;
      // Idle connections survive, so only top the pool up when it has fewer than wanted.
      if (pool.totalCount >= keep) { running = false; return; }
      const held: PoolClient[] = [];
      try {
        for (let i = 0; i < keep; i++) held.push(await pool.connect());
      } catch {
        // The next tick tries again.
      } finally {
        for (const c of held) c.release();
        running = false;
      }
    };
    void warm();
    this.keepWarm = setInterval(() => void warm(), 60_000);
    this.keepWarm.unref();
  }

  onModuleDestroy() {
    clearInterval(this.keepWarm);
  }

  async run<T>(user: Pick<GymUser, 'tenantId'>, work: (tx: Tx) => Promise<T>): Promise<T> {
    // The id is inlined into the batch, so it must be a UUID and nothing else.
    if (!UUID.test(user.tenantId)) throw new Error('Invalid tenant id');
    const client = await (this.db as unknown as { $client: Pool }).$client.connect();
    let failed = false;
    try {
      await client.query(`begin; select set_config('app.tenant_id', '${user.tenantId}', true), set_config('role', 'fitcheq_app', true)`);
      const result = await work(drizzle({ client }) as unknown as Tx);
      await client.query('commit');
      return result;
    } catch (error) {
      failed = true;
      await client.query('rollback').catch(() => undefined);
      throw error;
    } finally {
      // A connection whose rollback may not have landed is not reused.
      client.release(failed ? undefined : false);
    }
  }
}
