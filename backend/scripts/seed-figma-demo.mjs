// Creates (or tops up) a demo gym named "Prozone" that looks like the Figma prototype: three trainers, nine members with
// weights, payments, plans and marks. Local demo data only. The owner signs in with 9000000001 and the password below.
// Run (API running): API_URL=http://localhost:5010 node --env-file=.env scripts/seed-figma-demo.mjs
const B = `${process.env.API_URL ?? 'http://localhost:3000'}/v1`;
const env = process.env;
const PASS = 'demo-flow-pass-1';
const call = async (method, path, token, body) => {
  const r = await fetch(B + path, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await r.text();
  let data; try { data = JSON.parse(text); } catch { data = text; }
  if (r.status >= 400) throw new Error(`${method} ${path} -> ${r.status} ${text.slice(0, 200)}`);
  return data;
};
const date = (offset) => new Date(Date.now() + 5.5 * 3600e3 + offset * 86400e3).toISOString().slice(0, 10);

let owner;
try {
  owner = (await call('POST', '/auth/sign-in', null, { email: 'owner@prozone.example', password: PASS })).accessToken;
} catch {
  const admin = (await call('POST', '/platform/auth/sign-in', null, { email: env.SEED_ADMIN_EMAIL, password: env.SEED_ADMIN_PASSWORD })).accessToken;
  const planId = (await call('GET', '/platform/plans', admin)).find((p) => p.status === 'live').id;
  const gym = await call('POST', '/platform/gyms', admin, { gym: { name: 'Prozone', city: 'Dindigul' }, owner: { name: 'Prozone Owner', phone: '9000000001', email: 'owner@prozone.example' }, planId, cycle: 'monthly' });
  await call('POST', '/public/invites/accept', null, { token: gym.inviteToken, password: PASS });
  owner = (await call('POST', '/auth/sign-in', null, { email: 'owner@prozone.example', password: PASS })).accessToken;
  await call('PUT', '/gym', owner, { phone: '+91 90000 00001', address: 'Dindigul, Tamil Nadu' });
}
if ((await call('GET', '/members', owner)).length) {
  console.log('Prozone already has members; nothing to do.');
  process.exit(0);
}
await call('PATCH', '/account/profile', owner, { displayName: 'Prozone Owner', jobTitle: 'Owner', contactEmail: 'owner@prozone.example' });

const trainers = [];
for (const t of [
  ['Priya Raman', '9000000011', 'Fat loss and nutrition', 8, 'ACE CPT, Precision Nutrition L1', '6–10 am, 5–8 pm'],
  ['Kavya Nair (test trainer)', '9000000211', 'Strength and fat loss', 5, 'ACE CPT', '6–10 am'],
  ['Karthik Selvam', '9000000012', 'Strength and muscle gain', 6, 'NSCA-CPT', '7–11 am, 6–9 pm'],
]) {
  const r = await call('POST', '/staff', owner, { name: t[0], phone: t[1], role: 'trainer', speciality: t[2], experienceYears: t[3], certification: t[4], floorHours: t[5] });
  await call('POST', '/public/invites/accept', null, { token: r.inviteToken, password: PASS });
  trainers.push(r.staff.id);
}
const plans = await call('GET', '/fee-plans', owner);
const monthly = plans.find((p) => p.months === 1), quarterly = plans.find((p) => p.months === 3);

// name, phone, trainer, diet, goal, height, [weights: [daysAgo, kg]], ideal, target, paidUntil offset, plan, custom fee, workout days (ago) done, meals had days (ago)
const members = [
  ['Arjun Mehta', '9000000101', 0, 'non_veg', 'Lose weight', 176, [[54, 92.4], [19, 88.1], [12, 87.1], [4, 87.1]], 66.6, 80, 28, quarterly, null, [4], [0, 1, 2, 3, 4, 5]],
  ['Divya Krishnan', '9000000104', 0, 'veg', 'Lose weight', 165, [[40, 66.2], [10, 62.4]], 58.5, 62, -14, monthly, null, [], [1, 2, 3, 5]],
  ['Meera Iyer', '9000000102', 2, 'veg', 'Gain', 160, [[30, 54.1], [3, 56.4]], 56.4, 57, -7, monthly, null, [5], [0, 1, 2, 3, 4, 5, 6]],
  ['Noor Mohammed', '9629843122', null, 'non_veg', 'Lose weight', 170, [[20, 82], [6, 80.5]], 52.3, 75, -3, null, 100, [], []],
  ['Rahul Nair', '9000000105', 2, 'veg', 'Gain', 172, [[25, 65.8], [8, 65.9]], 63.6, 70, 2, monthly, null, [6], [0, 4]],
  ['Ravi Kumar (test member)', '9000000311', 1, 'veg', 'Lose weight', 178, [[35, 83.2], [5, 82]], 70, 74, 60, quarterly, null, [1], [0, 1, 2, 3]],
  ['sai bro', '9159995634', 1, 'non_veg', 'Lose weight', 174, [[12, 80]], 69.7, 75, 0, null, 500000, [], []],
  ['Sameer Khan', '9000000103', 0, 'non_veg', 'Lose weight', 180, [[45, 99], [9, 94.5]], 69.7, 90, 84, quarterly, null, [2], [0, 1, 3]],
  ['Thiruppathi', '9787637777', 2, 'non_veg', 'Lose weight', 168, [], null, null, null, null, null, [], []],
];
for (const [name, phone, tr, diet, goal, height, weights, ideal, target, due, plan, custom, doneAgo, mealsAgo] of members) {
  const m = await call('POST', '/members', owner, {
    name, phone, dietType: diet, goal, heightCm: height, trainerId: tr === null ? undefined : trainers[tr], feePlanId: plan?.id,
    customFeePaise: custom ?? undefined, targetWeightKg: target ?? undefined, joinedOn: date(-(weights[0]?.[0] ?? 14)),
    weightKg: weights[0]?.[1], paidUntil: due === null ? undefined : date(due),
  });
  const id = m.member.id;
  for (const [ago, kg] of weights.slice(1)) await call('POST', `/members/${id}/weights`, owner, { onDate: date(-ago), weightKg: kg });
  if (ideal) await call('PUT', `/members/${id}/goal`, owner, { idealWeightKg: ideal, targetWeightKg: target ?? undefined });
  if (due !== null && due >= 0) await call('POST', `/members/${id}/payments`, owner, { amountPaise: plan?.pricePaise ?? custom ?? 100000, method: 'upi', paidThrough: date(due), feePlanId: plan?.id, paidOn: date(Math.max(-due, 0) > 0 ? 0 : 0) });
  // Plans for the last seven days and the next three: a workout and two meals each day; then the marks.
  for (let d = -7; d <= 3; d++) {
    if (!weights.length && !doneAgo.length) break;
    await call('PUT', `/members/${id}/plan/${date(d)}`, owner, {
      meals: [{ slot: 1, description: 'Idli x3, sambar', calories: 330, proteinG: 11 }, { slot: 3, description: '2 phulka, dal, salad', calories: 520, proteinG: 21 }],
      workout: d % 2 === 0 ? { title: 'Full body A', details: 'Goblet squat | 4 × 10\nSeated row | 3 × 12\nPlank | 3 × 40 s', note: 'Warm up first' } : null,
    });
  }
  for (const ago of doneAgo) await call('PUT', `/members/${id}/marks/${date(-ago)}/workout`, owner, { status: 'done' }).catch(() => undefined);
  for (const ago of mealsAgo) {
    await call('PUT', `/members/${id}/marks/${date(-ago)}/meals/1`, owner, { status: 'had' }).catch(() => undefined);
    await call('PUT', `/members/${id}/marks/${date(-ago)}/meals/3`, owner, { status: 'had' }).catch(() => undefined);
  }
  console.log('seeded', name);
}
// Money received in earlier months, so the Business page chart has history.
console.log('done. Owner: 9000000001 /', PASS);
