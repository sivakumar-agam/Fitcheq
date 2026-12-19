// Brings gyms created before the Figma-parity release up to date: facility categories and quantities, exercise
// sequences and focus on library workouts, weekly diet templates, and starter workout week templates.
// Safe to run again: it only fills what is still empty. Run (after `pnpm build`): node --env-file=.env scripts/backfill-figma.mjs
import pg from 'pg';
import { detailsToExercises, guessCategory, weeksFromMeals } from '../dist/gym/library.logic.js';
import { focusFor, STARTER_FACILITIES, STARTER_WEEKS } from '../dist/gym/starter-content.js';

const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false }, max: 1 });
const q = (text, values) => pool.query(text, values);
const tenants = (await q('select id, name from fitcheq.tenants')).rows;
let facilities = 0, workouts = 0, diets = 0, weeksMade = 0;

for (const t of tenants) {
  // Facilities still on the column defaults get the starter values when the name matches, else a guess from the name.
  for (const f of (await q("select id, name from fitcheq.facilities where tenant_id = $1 and category = 'Amenities' and quantity = 1 and state = 'in_service'", [t.id])).rows) {
    const known = STARTER_FACILITIES.find((s) => s.name.toLowerCase() === f.name.toLowerCase());
    const category = known?.category ?? guessCategory(f.name);
    if (!known && category === 'Amenities') continue;
    await q('update fitcheq.facilities set category = $2, quantity = $3, state = $4 where id = $1', [f.id, category, known?.quantity ?? 1, known?.state ?? 'in_service']);
    facilities++;
  }
  // Library workouts written as free text get an exercise list, a focus and a duration.
  for (const w of (await q('select id, name, details, goal, minutes from fitcheq.workout_library where tenant_id = $1 and exercises is null', [t.id])).rows) {
    const focus = focusFor(w.name);
    await q('update fitcheq.workout_library set exercises = $2::jsonb, goal = coalesce(goal, $3), minutes = coalesce(minutes, $4) where id = $1', [w.id, JSON.stringify(detailsToExercises(w.details)), focus.goal, focus.minutes]);
    workouts++;
  }
  // One-day diet templates become weekly templates (the same meals every day of their diet type).
  for (const d of (await q('select id, diet_type, meals from fitcheq.diet_templates where tenant_id = $1 and weeks is null', [t.id])).rows) {
    await q('update fitcheq.diet_templates set weeks = $2::jsonb where id = $1', [d.id, JSON.stringify(weeksFromMeals(d.diet_type, d.meals))]);
    diets++;
  }
  // Starter week templates, built from whichever library workouts match by name.
  if (!(await q('select 1 from fitcheq.workout_week_templates where tenant_id = $1 limit 1', [t.id])).rowCount) {
    const library = (await q('select id, name from fitcheq.workout_library where tenant_id = $1', [t.id])).rows;
    const find = (name) => name && (library.find((l) => l.name.toLowerCase() === name.toLowerCase()) ?? library.find((l) => l.name.toLowerCase().includes(name.toLowerCase().split(' ')[0])));
    for (const w of STARTER_WEEKS) {
      const days = w.days.map((n) => find(n)?.id ?? null);
      if (days.filter(Boolean).length < 3) continue;
      await q('insert into fitcheq.workout_week_templates (tenant_id, name, days) values ($1, $2, $3::jsonb)', [t.id, w.name, JSON.stringify(days)]);
      weeksMade++;
    }
  }
}
console.log(`${tenants.length} gym(s) checked: ${facilities} facilities, ${workouts} workouts, ${diets} diet templates updated; ${weeksMade} week templates added`);
await pool.end();
