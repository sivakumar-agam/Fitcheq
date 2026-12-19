// Owners now sign in with their email. Gives existing owners without one the gym's email, else a placeholder you can change on My profile.
// Run: node --env-file=.env scripts/backfill-owner-email.mjs
import pg from 'pg';
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false }, max: 1 });
await pool.query(`update fitcheq.users set email = lower(btrim(email)) where email is not null and email <> lower(btrim(email))`);
const { rows } = await pool.query(`select u.id, u.phone, t.email as gym_email from fitcheq.users u
  join fitcheq.user_assignments a on a.user_id = u.id and a.role = 'owner'
  join fitcheq.tenants t on t.id = a.tenant_id
  where u.email is null or u.email = ''`);
for (const r of rows) {
  const email = (r.gym_email || `owner${r.phone.replace(/\D/g, '')}@fitcheq.local`).toLowerCase();
  await pool.query('update fitcheq.users set email = $1, updated_at = now() where id = $2', [email, r.id]);
  console.log(r.phone, '->', email);
}
console.log(`${rows.length} owner(s) updated`);
await pool.end();
