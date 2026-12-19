// Gives gyms created before starter content existed the same defaults a new gym gets.
// Only touches gyms that have no fee plans, no library items and no profile row. Run: node --env-file=.env scripts/backfill-starter.mjs
import pg from 'pg';
import { seedStarterContent } from '../dist/gym/starter-content.js';
import { drizzle } from 'drizzle-orm/node-postgres';
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false }, max: 1 });
const db = drizzle({ client: pool });
const { rows } = await pool.query(`select t.id, t.name from fitcheq.tenants t
  where not exists (select 1 from fitcheq.fee_plans f where f.tenant_id = t.id)
    and not exists (select 1 from fitcheq.workout_library w where w.tenant_id = t.id)
    and not exists (select 1 from fitcheq.gym_profile p where p.tenant_id = t.id)`);
for (const g of rows) { await db.transaction((tx) => seedStarterContent(tx, g.id, g.name)); console.log('seeded', g.name); }
console.log(`${rows.length} gym(s) updated`);
await pool.end();
