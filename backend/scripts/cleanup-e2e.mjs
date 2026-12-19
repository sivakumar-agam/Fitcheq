// Deletes the gyms created by scripts/e2e-gym.mjs (names starting "E2E ") and the people only they used.
import pg from 'pg';
const c = new pg.Client({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false } });
await c.connect();
const ids = (await c.query("select id from fitcheq.tenants where name like 'E2E %'")).rows.map((r) => r.id);
if (ids.length) {
  await c.query('delete from fitcheq.tenants where id = any($1)', [ids]); // cascades to everything the gym owned
  await c.query(`delete from fitcheq.users u where not exists (select 1 from fitcheq.user_assignments a where a.user_id = u.id)
                 and not exists (select 1 from fitcheq.members m where m.user_id = u.id) and not exists (select 1 from fitcheq.staff s where s.user_id = u.id)`);
}
console.log(`Removed ${ids.length} test gyms`);
await c.end();
