// End-to-end check of the gym API against a RUNNING server and the database in .env. Creates gyms named 'E2E …'.
// Run: API_URL=http://localhost:5010 node --env-file=.env scripts/e2e-gym.mjs   (start the API first; API_URL defaults to http://localhost:3000). Clean up with scripts/cleanup-e2e.mjs.
const B = `${process.env.API_URL ?? 'http://localhost:3000'}/v1`;
const env = process.env;
let failures = 0;
const ok = (name, cond, extra = '') => { console.log(`${cond ? 'PASS' : 'FAIL'}  ${name}${cond ? '' : '  ' + extra}`); if (!cond) failures++; };
async function call(method, path, token, body) {
  const r = await fetch(B + path, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) });
  const text = await r.text();
  let data; try { data = JSON.parse(text); } catch { data = text; }
  return { status: r.status, data };
}
const stamp = Date.now().toString().slice(-6);
const phone = (n) => `9${stamp.padStart(6, '0')}${n}00`.slice(0, 10).replace(/^(\d)/, '9');
const date = (offset) => new Date(Date.now() + 5.5 * 3600e3 + offset * 86400e3).toISOString().slice(0, 10);
const PASS = 'test-password-12';

const admin = (await call('POST', '/platform/auth/sign-in', null, { email: env.SEED_ADMIN_EMAIL, password: env.SEED_ADMIN_PASSWORD })).data.accessToken;
const plans = (await call('GET', '/platform/plans', admin)).data;
const planId = plans.find((p) => p.status === 'live').id;

async function onboard(label, ownerPhone) {
  const r = await call('POST', '/platform/gyms', admin, { gym: { name: `E2E ${label} ${stamp}` }, owner: { name: `Owner ${label}`, phone: ownerPhone, email: `owner${ownerPhone.slice(-6)}.${stamp}@e2e.example` }, planId, cycle: 'monthly' });
  const acc = await call('POST', '/public/invites/accept', null, { token: r.data.inviteToken, password: PASS });
  const ownerEmail = `owner${ownerPhone.slice(-6)}.${stamp}@e2e.example`;
  const login = await call('POST', '/auth/sign-in', null, { email: ownerEmail.toUpperCase(), password: PASS });
  ok('owner signs in with email (any case)', login.status === 200);
  ok('owner email sign-in with wrong password is 401', (await call('POST', '/auth/sign-in', null, { email: ownerEmail, password: 'nope-nope-nope' })).status === 401);
  return { tenantId: r.data.tenant.id, accepted: acc.status, login };
}
const A = await onboard('A', phone(1));
const Bg = await onboard('B', phone(2));
ok('owner A onboarded and signs in', A.login.status === 200 && A.login.data.role === 'owner', JSON.stringify(A.login.data));
const ownerA = A.login.data.accessToken, ownerB = Bg.login.data.accessToken;

console.log('\n-- wrong credentials');
ok('wrong password is 401', (await call('POST', '/auth/sign-in', null, { phone: phone(1), password: 'nope-nope-nope' })).status === 401);
ok('unknown phone is 401', (await call('POST', '/auth/sign-in', null, { phone: '9000000000', password: PASS })).status === 401);

console.log('\n-- fees, trainer, member');
const fp = await call('POST', '/fee-plans', ownerA, { name: 'Quarterly', months: 3, pricePaise: 360000 });
ok('fee plan created', fp.status === 201, JSON.stringify(fp.data));
const tr = await call('POST', '/staff', ownerA, { name: 'Trainer T', phone: phone(3), role: 'trainer' });
ok('trainer created with invite', tr.status === 201 && !!tr.data.inviteToken, JSON.stringify(tr.data));
await call('POST', '/public/invites/accept', null, { token: tr.data.inviteToken, password: PASS });
const trainerLogin = await call('POST', '/auth/sign-in', null, { phone: phone(3), password: PASS });
const trainer = trainerLogin.data.accessToken;
ok('trainer signs in', trainerLogin.data.role === 'trainer');
const m1 = await call('POST', '/members', ownerA, { name: 'Member One', phone: phone(4), heightCm: 170, weightKg: 80, trainerId: tr.data.staff.id, feePlanId: fp.data.id, dietType: 'veg', joinedOn: date(-10) });
ok('member created', m1.status === 201 && m1.data.member.memberNo === 1, JSON.stringify(m1.data));
const m2 = await call('POST', '/members', ownerA, { name: 'Member Two', phone: phone(5), trainerId: tr.data.staff.id, joinedOn: date(-10) });
const m3 = await call('POST', '/members', ownerA, { name: 'Member Three', phone: phone(6) });
ok('member numbers are sequential', m2.data.member.memberNo === 2 && m3.data.member.memberNo === 3);
ok('same phone twice is 409', (await call('POST', '/members', ownerA, { name: 'Dup', phone: phone(4) })).status === 409);
await call('POST', '/public/invites/accept', null, { token: m1.data.inviteToken, password: PASS });
const memberLogin = await call('POST', '/auth/sign-in', null, { phone: phone(4), password: PASS });
const member = memberLogin.data.accessToken;
ok('member signs in', memberLogin.data.role === 'member');
const mid = m1.data.member.id;

console.log('\n-- trainer scope');
const tList = (await call('GET', '/members', trainer)).data;
ok('trainer sees only own 2 clients', tList.length === 2 && tList.every((m) => m.trainerName === 'Trainer T'), JSON.stringify(tList.map((m) => m.name)));
ok("trainer cannot open another trainer's member", (await call('GET', `/members/${m3.data.member.id}`, trainer)).status === 404);
ok('trainer cannot create members', (await call('POST', '/members', trainer, { name: 'x', phone: phone(7) })).status === 403);
ok('trainer cannot see fees', (await call('GET', '/fee-plans', trainer)).status === 403);

console.log('\n-- plans and marks');
for (const d of [-2, -1, 0, 1, 2]) {
  await call('PUT', `/members/${mid}/plan/${date(d)}/meals`, trainer, { meals: [{ slot: 1, description: 'Oats and fruit', calories: 350, proteinG: 12 }, { slot: 3, description: 'Rice, dal, veg', calories: 600 }] });
  await call('PUT', `/members/${mid}/plan/${date(d)}/workout`, trainer, { title: 'Push day', details: 'Bench 4x8' });
}
const plan = await call('GET', `/members/${mid}/plan?from=${date(-2)}&to=${date(2)}`, trainer);
ok('plan has 5 days with 2 meals each', plan.data.days?.length === 5 && plan.data.days.every((d) => d.meals.length === 2), JSON.stringify(plan.data).slice(0, 200));
ok('member marks meal had', (await call('PUT', `/me/marks/${date(0)}/meals/1`, member, { status: 'had' })).status === 204);
ok('member marks workout done', (await call('PUT', `/me/marks/${date(0)}/workout`, member, { status: 'done' })).status === 204);
await call('PUT', `/me/marks/${date(-1)}/workout`, member, { status: 'done' });
ok('cannot mark the future', (await call('PUT', `/me/marks/${date(1)}/workout`, member, { status: 'done' })).status === 400);
ok('cannot mark more than 7 days back', (await call('PUT', `/me/marks/${date(-9)}/workout`, member, { status: 'done' })).status === 400);
ok('cannot mark an unplanned slot', (await call('PUT', `/me/marks/${date(0)}/meals/5`, member, { status: 'had' })).status === 400);
ok('trainer marks on behalf', (await call('PUT', `/members/${mid}/marks/${date(-1)}/meals/1`, trainer, { status: 'had' })).status === 204);
ok('member can clear a mark', (await call('PUT', `/me/marks/${date(0)}/meals/3`, member, { status: 'skipped' })).status === 204 && (await call('PUT', `/me/marks/${date(0)}/meals/3`, member, { status: null })).status === 204);
const today = await call('GET', '/me/today', member);
ok('member today shows marks', today.data.today?.workout?.status === 'done' && today.data.today.meals[0].status === 'had', JSON.stringify(today.data).slice(0, 300));
ok('member cannot open staff routes', (await call('GET', '/members', member)).status === 403);
ok("member cannot see another member's plan via staff route", (await call('GET', `/members/${m2.data.member.id}/plan`, member)).status === 403);

console.log('\n-- copy and templates');
const copy = await call('POST', `/members/${mid}/plan/copy`, trainer, { fromDate: date(0), toDates: [date(1), date(3)] });
ok('copy skips planned day, fills empty day', copy.data.copied?.[0] === date(3) && copy.data.skipped?.[0] === date(1), JSON.stringify(copy.data));
const tpl = await call('POST', '/library/diet-templates', trainer, { name: 'Veg day', dietType: 'veg', meals: [{ slot: 1, description: 'Idli', calories: 300 }, { slot: 2, description: 'Fruit' }, { slot: 3, description: 'Meals' }, { slot: 4, description: 'Sundal' }, { slot: 5, description: 'Chapati' }] });
const ap = await call('POST', `/members/${mid}/plan/apply-template`, trainer, { templateId: tpl.data.id, startDate: date(4), days: 3 });
ok('template applied for 3 days', ap.data.applied?.length === 3, JSON.stringify(ap.data));
const before = (await call('GET', `/members/${mid}/plan?from=${date(0)}&to=${date(0)}`, trainer)).data.days[0];
await call('POST', `/members/${mid}/plan/copy`, trainer, { fromDate: date(2), toDates: [date(0)], overwrite: true });
const after = (await call('GET', `/members/${mid}/plan?from=${date(0)}&to=${date(0)}`, trainer)).data.days[0];
ok('copy overwrite keeps marks on the day', after.workout.status === 'done' && after.meals.find((m) => m.slot === 1).status === 'had', JSON.stringify(after));

console.log('\n-- payments and fees');
const pay = await call('POST', `/members/${mid}/payments`, ownerA, { amountPaise: 360000, method: 'upi', reference: 'U1' });
ok('payment extends paid-until by the plan months', pay.status === 201 && pay.data.paidUntil > date(80), JSON.stringify(pay.data));
const detail = (await call('GET', `/members/${mid}`, ownerA)).data;
ok('detail: fee paid, BMI computed, 1 payment', detail.fee === 'paid' && detail.bmi === 27.7 && detail.payments.length === 1, JSON.stringify({ f: detail.fee, b: detail.bmi }));
ok('detail: ideal weight and healthy range', detail.idealWeightKg === 62.1 && detail.healthyRangeKg[1] === 66.2);
const overdue = (await call('GET', '/members?fee=overdue', ownerA)).data;
ok('the two unpaid members are overdue', overdue.length === 2);
ok('payment without plan or months is 400', (await call('POST', `/members/${m3.data.member.id}/payments`, ownerA, { amountPaise: 100, method: 'cash' })).status === 400);
ok('trainer cannot record payment', (await call('POST', `/members/${mid}/payments`, trainer, { amountPaise: 100, method: 'cash', months: 1 })).status === 403);

console.log('\n-- performance');
const clients = (await call('GET', '/coaching/clients?days=7', ownerA)).data;
const byName = Object.fromEntries(clients.clients.map((c) => [c.name, c]));
ok('clients ranked, counts add up', clients.total === 3 && Object.values(clients.counts).reduce((a, b) => a + b, 0) === 3, JSON.stringify(clients.counts));
ok('member one is not at risk', ['on_track', 'needs_attention'].includes(byName['Member One'].status), byName['Member One'].status);
ok('member three (nothing planned, joined today) is getting started', byName['Member Three'].status === 'getting_started', byName['Member Three'].status);
const trainers = (await call('GET', '/coaching/trainers?days=7', ownerA)).data;
ok('trainer score has four components', trainers.trainers[0].score !== null && Object.keys(trainers.trainers[0].components).length === 4, JSON.stringify(trainers));
const ownScore = (await call('GET', '/coaching/trainers?days=7', trainer)).data;
ok('trainer sees only own score', ownScore.trainers.length === 1);
const rem = await call('POST', `/members/${m2.data.member.id}/reminders`, trainer, { message: 'Come in tomorrow!' });
ok('reminder saved', rem.status === 201);
const tToday = await call('GET', '/coaching/today', trainer);
ok('trainer today: came / away / missing plans', tToday.status === 200 && tToday.data.came.length === 1 && Array.isArray(tToday.data.missingPlans), JSON.stringify(tToday.data).slice(0, 200));
const ov = await call('GET', '/reports/overview', ownerA);
ok('overview has fees and month totals', ov.data.fees && ov.data.collectedByMonth.length === 1, JSON.stringify(ov.data).slice(0, 200));

console.log('\n-- tenant isolation');
ok("gym B's list is empty", (await call('GET', '/members', ownerB)).data.length === 0);
ok("gym B cannot open gym A's member", (await call('GET', `/members/${mid}`, ownerB)).status === 404);
ok("gym B cannot pay gym A's member", (await call('POST', `/members/${mid}/payments`, ownerB, { amountPaise: 1, method: 'cash', months: 1 })).status === 404);
ok("gym B cannot edit gym A's member", (await call('PATCH', `/members/${mid}`, ownerB, { name: 'Hacked' })).status === 404);
ok("gym B sees none of A's fee plans (only its own starter plans)", !(await call('GET', '/fee-plans', ownerB)).data.some((p) => p.id === fp.data.id));
ok('gym B cannot assign A\'s trainer', (await call('POST', '/members', ownerB, { name: 'Z', phone: phone(8), trainerId: tr.data.staff.id })).status === 400);
ok('gym B staff list has no A trainer', (await call('GET', '/staff', ownerB)).data.length === 0);

console.log('\n-- token kinds');
ok('gym token refused on platform routes', (await call('GET', '/platform/gyms', ownerA)).status === 403);
ok('gym token refused on platform dashboard', (await call('GET', '/platform/dashboard', ownerA)).status === 403);
ok('platform token refused on gym routes', (await call('GET', '/members', admin)).status === 403);
ok('no token is 401', (await call('GET', '/members', null)).status === 401);

console.log('\n-- starter content and legal templates');
const lib0 = (await call('GET', '/library', ownerB)).data;
ok('a new gym starts with fee plans', (await call('GET', '/fee-plans', ownerB)).data.length >= 4);
ok('a new gym starts with workouts and diet templates', lib0.workouts.length >= 5 && lib0.dietTemplates.length >= 3, JSON.stringify(Object.keys(lib0)));
ok('a new gym starts with facilities and a welcome message', (await call('GET', '/facilities', ownerB)).data.length >= 5 && (await call('GET', '/posts', ownerB)).data.some((p) => p.title.startsWith('Welcome')));
const legal = await call('GET', '/public/legal');
ok('legal list is public and has three documents', legal.status === 200 && legal.data.length === 3);
for (const slug of ['terms', 'privacy', 'data-policy']) { const d = await call('GET', `/public/legal/${slug}`); ok(`legal ${slug} has sections`, d.status === 200 && d.data.sections.length >= 8 && !!d.data.version); }
ok('unknown legal document is 404', (await call('GET', '/public/legal/nope')).status === 404);
const perf = await call('GET', '/platform/dashboard/perf', admin);
ok('admin sees the performance report', perf.status === 200 && perf.data.routes.length > 0 && perf.data.timeoutMs <= 50000);
ok('gym users cannot read the performance report', (await call('GET', '/platform/dashboard/perf', ownerA)).status === 403);
const t0 = Date.now(); await call('GET', '/members', ownerA); const t1 = Date.now(); await call('GET', '/members', ownerA);
ok('a repeated read is served from memory (under 100 ms)', Date.now() - t1 < 100, String(Date.now() - t1) + ' ms');
await call('POST', '/posts', ownerA, { kind: 'message', title: 'cache probe' });
ok('a change clears remembered reads', (await call('GET', '/posts', member)).data.some((p) => p.title === 'cache probe'));
const slowest = [];
for (const path of ['/members', '/reports/overview', '/coaching/clients', '/coaching/trainers', '/library', '/staff']) { const a = Date.now(); const r = await call('GET', path + (path === '/members' ? '?x=1' : ''), ownerA); slowest.push([path, Date.now() - a, r.status]); }
ok('every main read finishes under 10 s (limit is 50 s)', slowest.every(([, ms, st]) => ms < 10000 && st === 200), JSON.stringify(slowest));
console.log('   timings:', slowest.map(([p, ms]) => `${p} ${ms}ms`).join(', '));

console.log('\n-- gym details and opening hours');
const day = (sessions, closed = false) => ({ closed, sessions });
const week = (d) => ({ mon: d, tue: d, wed: d, thu: d, fri: d, sat: d, sun: d });
const g0 = await call('GET', '/gym', member);
ok('member reads the starter gym details and hours', g0.status === 200 && g0.data.name.startsWith('E2E A') && g0.data.hoursSet === true && g0.data.hours.sun.closed === true && g0.data.about.length > 10, JSON.stringify(g0.data).slice(0, 200));
ok('close before open is refused', (await call('PUT', '/gym', ownerA, { hours: week(day([{ open: '10:00', close: '09:00' }])) })).status === 400);
ok('overlapping sessions are refused', (await call('PUT', '/gym', ownerA, { hours: week(day([{ open: '06:00', close: '10:00' }, { open: '09:00', close: '12:00' }])) })).status === 400);
ok('an open day without a session is refused', (await call('PUT', '/gym', ownerA, { hours: week(day([])) })).status === 400);
ok('bad time format is refused', (await call('PUT', '/gym', ownerA, { hours: week(day([{ open: '6am', close: '10pm' }])) })).status === 400);
ok('trainer cannot edit gym details', (await call('PUT', '/gym', trainer, { phone: '9999999999' })).status === 403);
ok('member cannot edit gym details', (await call('PUT', '/gym', member, { phone: '9999999999' })).status === 403);
const saved = await call('PUT', '/gym', ownerA, { phone: '9876543210', address: '1 Test Street', about: 'E2E gym', hours: week(day([{ open: '00:00', close: '23:59' }])) });
ok('owner saves details with two-session-capable hours', saved.status === 200 && saved.data.hoursSet && saved.data.openNow.open === true, JSON.stringify(saved.data).slice(0, 200));
ok('closed days need no sessions', (await call('PUT', '/gym', ownerA, { hours: { ...week(day([{ open: '06:00', close: '10:00' }, { open: '17:00', close: '21:00' }])), sun: day([], true) } })).status === 200);
const g1 = (await call('GET', '/gym', member)).data;
ok('member sees saved hours, phone kept from the earlier save', g1.phone === '9876543210' && g1.hours.sun.closed === true && g1.hours.mon.sessions.length === 2, JSON.stringify(g1).slice(0, 200));
ok("gym B does not see gym A's phone", (await call('GET', '/gym', ownerB)).data.phone !== '9876543210');

console.log('\n-- facilities');
const fac = await call('POST', '/facilities', ownerA, { name: 'Treadmill 1' });
ok('owner adds a facility, default status working', fac.status === 201 && fac.data.status === 'working', JSON.stringify(fac.data));
ok('member and trainer read facilities', (await call('GET', '/facilities', member)).data.some((f) => f.id === fac.data.id) && (await call('GET', '/facilities', trainer)).status === 200);
ok('member cannot add a facility', (await call('POST', '/facilities', member, { name: 'X' })).status === 403);
ok('owner marks it under repair', (await call('PATCH', `/facilities/${fac.data.id}`, ownerA, { status: 'under_repair', notes: 'belt' })).data.status === 'under_repair');
ok('bad status refused', (await call('PATCH', `/facilities/${fac.data.id}`, ownerA, { status: 'broken' })).status === 400);
ok("gym B sees none of A's facilities and cannot edit them", !(await call('GET', '/facilities', ownerB)).data.some((f) => f.id === fac.data.id) && (await call('PATCH', `/facilities/${fac.data.id}`, ownerB, { name: 'Hacked' })).status === 404);
ok('owner deletes it', (await call('DELETE', `/facilities/${fac.data.id}`, ownerA)).status === 204 && !(await call('GET', '/facilities', ownerA)).data.some((f) => f.id === fac.data.id));

console.log('\n-- messages and events');
ok('an event needs a date', (await call('POST', '/posts', ownerA, { kind: 'event', title: 'Yoga' })).status === 400);
const msg = await call('POST', '/posts', ownerA, { kind: 'message', title: 'Closed Sunday', body: 'Holiday' });
const ev = await call('POST', '/posts', ownerA, { kind: 'event', title: 'Yoga day', body: 'Bring a mat', eventOn: date(3) });
const oldEv = await call('POST', '/posts', ownerA, { kind: 'event', title: 'Old event', eventOn: date(-5) });
ok('owner posts a message and an event', msg.status === 201 && ev.status === 201 && ev.data.eventOn === date(3), JSON.stringify([msg.data, ev.data]));
const posts = (await call('GET', '/posts', member)).data;
ok('member sees message and upcoming event, not an old event', posts.some((p) => p.title === 'Closed Sunday') && posts.some((p) => p.title === 'Yoga day') && !posts.some((p) => p.title === 'Old event'), JSON.stringify(posts.map((p) => p.title)));
ok('filter by kind works', (await call('GET', '/posts?kind=event', member)).data.every((p) => p.kind === 'event'));
ok('member and trainer cannot post', (await call('POST', '/posts', member, { kind: 'message', title: 'x' })).status === 403 && (await call('POST', '/posts', trainer, { kind: 'message', title: 'x' })).status === 403);
ok("gym B sees none of A's posts", !(await call('GET', '/posts', ownerB)).data.some((p) => p.title === 'Closed Sunday'));
ok('owner deletes a post', (await call('DELETE', `/posts/${msg.data.id}`, ownerA)).status === 204);

console.log('\n-- privacy consent, own details, goals');
const notice = await call('GET', '/privacy-notice', member);
ok('privacy notice is served with a version', notice.status === 200 && !!notice.data.version && notice.data.text.length > 50);
ok('member weight is refused before consent (409)', (await call('POST', '/me/weights', member, { weightKg: 79 })).status === 409);
ok('staff can still log weight for the member', (await call('POST', `/members/${mid}/weights`, ownerA, { weightKg: 80.5 })).status === 201);
ok('member accepts the notice', (await call('POST', '/me/consent', member, { version: notice.data.version })).status === 201);
ok('member weight works after consent', (await call('POST', '/me/weights', member, { weightKg: 79.5 })).status === 201);
ok('profile shows consent recorded', !!(await call('GET', '/me/profile', member)).data.consentAt);
const own = await call('PATCH', '/me/profile', member, { heightCm: 172, goal: 'Lose 8 kg', dietType: 'non_veg', targetWeightKg: 72.5, idealWeightKg: 40 });
ok('member edits height, goal, diet and target', own.status === 200 && own.data.heightCm === 172 && own.data.targetWeightKg === 72.5 && own.data.dietType === 'non_veg', JSON.stringify(own.data).slice(0, 200));
ok("member cannot set the trainer's ideal weight", own.data.idealWeightKg === null || own.data.idealWeightKg === undefined);
ok('unrealistic height is refused', (await call('PATCH', '/me/profile', member, { heightCm: 20 })).status === 400);
ok('unrealistic target is refused', (await call('PATCH', '/me/profile', member, { targetWeightKg: 500 })).status === 400);
ok('trainer sets ideal and target for own client', (await call('PUT', `/members/${mid}/goal`, trainer, { idealWeightKg: 70, targetWeightKg: 73 })).data.idealWeightKg === 70);
ok('unrealistic ideal is refused', (await call('PUT', `/members/${mid}/goal`, trainer, { idealWeightKg: 5 })).status === 400);
ok("trainer cannot set goals for someone else's client", (await call('PUT', `/members/${m3.data.member.id}/goal`, trainer, { idealWeightKg: 70 })).status === 404);
ok('member cannot use the trainer goal route', (await call('PUT', `/members/${mid}/goal`, member, { idealWeightKg: 70 })).status === 403);
const prof = (await call('GET', `/members/${mid}`, trainer)).data;
ok('profile carries ideal, target and BMI', prof.idealWeightKg === 70 && prof.targetWeightKg === 73 && prof.bmi > 20, JSON.stringify([prof.idealWeightKg, prof.targetWeightKg, prof.bmi]));

console.log('\n-- reminders reach the member');
ok('trainer sends a reminder', (await call('POST', `/members/${mid}/reminders`, trainer, { message: 'See you tomorrow?' })).status === 201);
const myReminders = (await call('GET', '/me/reminders', member)).data;
ok('member sees it in their app', myReminders.length >= 1 && myReminders.some((r) => r.message === 'See you tomorrow?'), JSON.stringify(myReminders));
ok("another member does not see it", (await call('GET', '/me/reminders', ownerA)).status === 403);

console.log('\n-- password change');
ok('wrong current password is refused', (await call('POST', '/auth/password', ownerA, { currentPassword: 'wrong-wrong-1', newPassword: 'brand-new-pass-1' })).status === 400);
ok('short new password is refused', (await call('POST', '/auth/password', ownerA, { currentPassword: PASS, newPassword: 'short' })).status === 400);
ok('owner changes password', (await call('POST', '/auth/password', ownerA, { currentPassword: PASS, newPassword: 'brand-new-pass-1' })).status === 204);
ok('old password no longer works, new one does', (await call('POST', '/auth/sign-in', null, { phone: phone(1), password: PASS })).status === 401 && (await call('POST', '/auth/sign-in', null, { phone: phone(1), password: 'brand-new-pass-1' })).status === 200);
await call('POST', '/auth/password', ownerA, { currentPassword: 'brand-new-pass-1', newPassword: PASS });

console.log('\n-- fee plan delete, library edit');
ok('a fee plan in use cannot be deleted (409)', (await call('DELETE', `/fee-plans/${fp.data.id}`, ownerA)).status === 409);
const spare = await call('POST', '/fee-plans', ownerA, { name: 'Spare', months: 1, pricePaise: 100000 });
ok('an unused fee plan can be deleted', (await call('DELETE', `/fee-plans/${spare.data.id}`, ownerA)).status === 204);
ok('trainer cannot delete fee plans', (await call('DELETE', `/fee-plans/${spare.data.id}`, trainer)).status === 403);
const wk = await call('POST', '/library/workouts', trainer, { name: 'Pull day', details: 'Rows' });
ok('trainer edits a library workout', (await call('PATCH', `/library/workouts/${wk.data.id}`, trainer, { details: 'Rows and curls' })).data.details === 'Rows and curls');
ok("gym B cannot edit A's workout", (await call('PATCH', `/library/workouts/${wk.data.id}`, ownerB, { name: 'Hacked' })).status === 404);
const dt = await call('POST', '/library/diet-templates', trainer, { name: 'Veg', dietType: 'veg', meals: [{ slot: 1, description: 'Idli' }] });
ok('trainer edits a diet template', (await call('PATCH', `/library/diet-templates/${dt.data.id}`, trainer, { name: 'Veg 1800' })).data.name === 'Veg 1800');
ok('member cannot edit the library', (await call('PATCH', `/library/workouts/${wk.data.id}`, member, { name: 'x' })).status === 403);

console.log('\n-- account deletion request');
const m4 = await call('POST', '/members', ownerA, { name: 'Member Four', phone: phone(7), trainerId: tr.data.staff.id });
await call('POST', '/public/invites/accept', null, { token: m4.data.inviteToken, password: PASS });
const member4 = (await call('POST', '/auth/sign-in', null, { phone: phone(7), password: PASS })).data.accessToken;
const dr1 = await call('POST', '/account/deletion-request', member4, { reason: 'Moving away' });
const dr2 = await call('POST', '/account/deletion-request', member4, {});
ok('member asks for deletion; asking twice reuses the open request', dr1.status === 201 && dr2.data.id === dr1.data.id, JSON.stringify([dr1.status, dr2.data]));
ok('owner sees the open request with name and role', (await call('GET', '/deletion-requests', ownerA)).data.some((r) => r.id === dr1.data.id && r.personName === 'Member Four' && r.role === 'member'));
ok('trainer and member cannot list requests', (await call('GET', '/deletion-requests', trainer)).status === 403 && (await call('GET', '/deletion-requests', member4)).status === 403);
ok("gym B does not see A's requests", (await call('GET', '/deletion-requests', ownerB)).data.length === 0);
ok('ignoring a request keeps the member', (await call('PATCH', `/deletion-requests/${dr1.data.id}`, ownerA, { status: 'ignored' })).status === 200 && (await call('GET', '/me/today', member4)).status === 200);
const dr3 = await call('POST', '/account/deletion-request', member4, {});
ok('a new request can be made after one was handled', dr3.data.id !== dr1.data.id);
ok('approving archives the member and locks the login', (await call('PATCH', `/deletion-requests/${dr3.data.id}`, ownerA, { status: 'done' })).status === 200 && (await call('GET', '/me/today', member4)).status === 401);
ok('a handled request cannot be handled twice (409)', (await call('PATCH', `/deletion-requests/${dr3.data.id}`, ownerA, { status: 'done' })).status === 409);
ok('the archived member leaves the active list', !(await call('GET', '/members', ownerA)).data.some((x) => x.name === 'Member Four'));

console.log('\n-- OTP sign-in for members and trainers');
ok('OTP request answers the same for unknown numbers', (await call('POST', '/auth/otp/request', null, { phone: '9111111111' })).data.sent === true);
ok('OTP verify with no code issued is refused', (await call('POST', '/auth/otp/verify', null, { phone: phone(5), code: '123456' })).status === 401);
ok('OTP code must be 6 digits', (await call('POST', '/auth/otp/verify', null, { phone: phone(5), code: '12' })).status === 400);

{ // Figma parity checks run in gym B, in their own block so their names stay out of the checks above
console.log('\n-- Figma parity: meta, workspace profile, gym profile (gym B)');
const uuidZero = () => '00000000-0000-4000-8000-000000000000';
/** The next date (today or later this week) that falls on the given weekday, 0 = Sunday. */
const nextDow = (dow) => { for (let i = 0; i < 7; i++) if (new Date(`${date(i)}T00:00:00Z`).getUTCDay() === dow) return date(i); };
const meta = await call('GET', '/meta', ownerB);
ok('meta lists meal slots, focuses, categories, states and score weights', meta.status === 200 && meta.data.mealSlots.length === 5 && meta.data.mealSlots[3].label === 'Evening snack' && meta.data.workoutFocuses.length === 4 && meta.data.facilityCategories.length === 5 && meta.data.facilityStates.some((x) => x.label === 'New') && meta.data.scoreWeights.length === 4, JSON.stringify(meta.data).slice(0, 200));
const prof0 = await call('GET', '/account/profile', ownerB);
ok('workspace profile: name, mobile, empty job title and email', prof0.status === 200 && prof0.data.displayName === 'Owner B' && prof0.data.mobile === `+91${phone(2)}` && prof0.data.jobTitle === '' && /@e2e\.example$/.test(prof0.data.contactEmail), JSON.stringify(prof0.data));
const prof1 = await call('PATCH', '/account/profile', ownerB, { displayName: 'Owner Beta', jobTitle: 'Gym manager', contactEmail: 'beta@example.com' });
ok('owner saves name, job title and email', prof1.status === 200 && prof1.data.displayName === 'Owner Beta' && prof1.data.jobTitle === 'Gym manager' && prof1.data.contactEmail === 'beta@example.com', JSON.stringify(prof1.data));
ok('the saved profile is read back', (await call('GET', '/account/profile', ownerB)).data.jobTitle === 'Gym manager' && (await call('GET', '/auth/me', ownerB)).data.name === 'Owner Beta');
ok('an invalid email is refused', (await call('PATCH', '/account/profile', ownerB, { contactEmail: 'nope' })).status === 400);
ok('an empty name is refused', (await call('PATCH', '/account/profile', ownerB, { displayName: '  ' })).status === 400);
ok('the owner email cannot be emptied (it is the sign-in)', (await call('PATCH', '/account/profile', ownerB, { contactEmail: '' })).status === 400);
ok('the profile page is for staff only (no token is 401)', (await call('GET', '/account/profile', null)).status === 401);

const sched = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'].map((_, i) => ({ closed: false, opens: '05:30', closes: i === 6 ? '12:00' : '12:30', eveningOpens: i === 6 ? '' : '16:00', eveningCloses: i === 6 ? '' : '23:00' }));
const gymSave = await call('PUT', '/gym', ownerB, { name: `E2E B ${stamp} Fitness`, phone: '+91 90000 00001', address: 'Dindigul, Tamil Nadu', schedule: sched });
ok('gym profile saves name and weekly schedule', gymSave.status === 200 && gymSave.data.name === `E2E B ${stamp} Fitness` && gymSave.data.hours.sun.sessions.length === 1 && gymSave.data.hours.mon.sessions.length === 2 && gymSave.data.timezone === 'Asia/Kolkata', JSON.stringify(gymSave.data).slice(0, 300));
ok('gym schedule comes back one row per weekday', gymSave.data.schedule.length === 7 && gymSave.data.schedule[0].day === 'Monday' && gymSave.data.schedule[0].eveningOpens === '16:00' && gymSave.data.schedule[6].eveningOpens === '');
ok('an overlapping evening session is refused', (await call('PUT', '/gym', ownerB, { schedule: sched.map((d, i) => (i === 0 ? { ...d, eveningOpens: '12:00' } : d)) })).status === 400);
ok('a schedule needs seven days', (await call('PUT', '/gym', ownerB, { schedule: sched.slice(0, 3) })).status === 400);
ok('the new gym name shows in the sign-in choices', (await call('POST', '/auth/sign-in', null, { phone: phone(2), password: PASS })).data.gym.name === `E2E B ${stamp} Fitness`);

console.log('\n-- Figma parity: facilities');
const f1 = await call('POST', '/facilities', ownerB, { name: 'Air bikes', category: 'Cardio', quantity: 3, state: 'new', notes: 'Ask a trainer for an intro' });
ok('facility with category, quantity and state New', f1.status === 201 && f1.data.category === 'Cardio' && f1.data.quantity === 3 && f1.data.state === 'new' && f1.data.stateLabel === 'New' && f1.data.status === 'working', JSON.stringify(f1.data));
const f2 = await call('POST', '/facilities', ownerB, { name: 'Cable crossover', category: 'Machines', quantity: 1, state: 'under_repair', notes: 'Left cable being replaced' });
ok('facility under repair keeps the older status too', f2.data.state === 'under_repair' && f2.data.stateLabel === 'Under repair' && f2.data.status === 'under_repair');
const f3 = await call('POST', '/facilities', ownerB, { name: 'Old style', status: 'under_repair' });
ok('the older status field still works', f3.status === 201 && f3.data.state === 'under_repair' && f3.data.category === 'Amenities' && f3.data.quantity === 1);
ok('editing state, category and quantity', (await call('PATCH', `/facilities/${f1.data.id}`, ownerB, { state: 'in_service', category: 'Functional', quantity: 4 })).data.stateLabel === 'In service');
ok('an unknown category is refused', (await call('POST', '/facilities', ownerB, { name: 'X', category: 'Sauna' })).status === 400);
ok('a quantity of 0 is refused', (await call('POST', '/facilities', ownerB, { name: 'X', quantity: 0 })).status === 400);
const fs = (await call('GET', '/facilities/summary', ownerB)).data;
ok('facility summary counts entries, quantity and repairs', fs.entries >= 8 && fs.underRepair >= 3 && fs.totalQuantity >= fs.entries && fs.byCategory.Cardio >= 1 && fs.byCategory.Machines >= 1, JSON.stringify(fs));
ok('the starter facilities carry categories and quantities', (await call('GET', '/facilities', ownerB)).data.filter((f) => f.category !== 'Amenities').length >= 5);

console.log('\n-- Figma parity: trainer profile');
const trB = await call('POST', '/staff', ownerB, { name: 'Priya Raman', phone: phone(17), role: 'trainer', speciality: 'Fat loss and nutrition', experienceYears: 8, certification: 'ACE CPT, Precision Nutrition L1', floorHours: '6–10 am, 5–8 pm', bio: 'Works with beginners.' });
ok('trainer created with experience, certification and floor hours', trB.status === 201 && trB.data.staff.experienceYears === 8 && trB.data.staff.certification.startsWith('ACE') && trB.data.staff.floorHours === '6–10 am, 5–8 pm', JSON.stringify(trB.data.staff));
const trB2 = await call('POST', '/staff', ownerB, { name: 'Karthik Selvam', phone: phone(9), role: 'trainer' });
ok('profile fields are optional', trB2.status === 201 && trB2.data.staff.experienceYears === null);
ok('trainer profile edits save and clear', (await call('PATCH', `/staff/${trB2.data.staff.id}`, ownerB, { experienceYears: 6, certification: 'NSCA-CPT', floorHours: '7–11 am' })).data.experienceYears === 6 && (await call('PATCH', `/staff/${trB2.data.staff.id}`, ownerB, { certification: null })).data.certification === null);
ok('negative years are refused', (await call('PATCH', `/staff/${trB2.data.staff.id}`, ownerB, { experienceYears: -1 })).status === 400);
const staffList = (await call('GET', '/staff', ownerB)).data;
ok('the staff list carries the profile and client counts', staffList.some((x) => x.name === 'Priya Raman' && x.experienceYears === 8 && x.clients === 0 && x.floorHours));
await call('POST', '/public/invites/accept', null, { token: trB.data.inviteToken, password: PASS });
const trainerB = (await call('POST', '/auth/sign-in', null, { phone: phone(17), password: PASS })).data.accessToken;
ok('a trainer can edit their own workspace profile', (await call('PATCH', '/account/profile', trainerB, { jobTitle: 'Head trainer' })).data.jobTitle === 'Head trainer');

console.log('\n-- Figma parity: fee plans, members, directory');
const fpB = (await call('GET', '/fee-plans', ownerB)).data;
const monthly = fpB.find((p) => p.months === 1);
ok('fee plans list how many members are on each plan', fpB.every((p) => p.members === 0));
await call('PATCH', `/fee-plans/${monthly.id}`, ownerB, { active: false });
ok('renaming a retired plan does not bring it back', (await call('PATCH', `/fee-plans/${monthly.id}`, ownerB, { name: 'Monthly (old)' })).data.active === false);
await call('PATCH', `/fee-plans/${monthly.id}`, ownerB, { active: true, name: 'Monthly' });
const mk = (name, n, extra = {}) => call('POST', '/members', ownerB, { name, phone: phone(n), ...extra });
const arjun = await mk('Arjun Mehta', 11, { heightCm: 176, weightKg: 92.4, targetWeightKg: 80, trainerId: trB.data.staff.id, dietType: 'non_veg', goal: 'Lose weight', feePlanId: monthly.id, paidUntil: date(20), joinedOn: date(-40) });
ok('member created with start weight, target and paid-through date', arjun.status === 201 && arjun.data.member.startWeightKg === 92.4 && arjun.data.member.paidUntil === date(20), JSON.stringify(arjun.data.member));
const divya = await mk('Divya Krishnan', 12, { trainerId: trB.data.staff.id, dietType: 'veg', paidUntil: date(-14), feePlanId: monthly.id, joinedOn: date(-40) });
const noor = await mk('Noor Mohammed', 13, { customFeePaise: 500000, paidUntil: date(2), joinedOn: date(-5) });
const thiru = await mk('Thiruppathi', 14, {});
ok('members created with a custom fee and no payment date', noor.status === 201 && noor.data.member.customFeePaise === 500000 && thiru.status === 201);
const aId = arjun.data.member.id, dId = divya.data.member.id, nId = noor.data.member.id, tId = thiru.data.member.id;
const aDetail = (await call('GET', `/members/${aId}`, ownerB)).data;
ok('member detail: membership label, start weight, plan name, BMI', aDetail.membership.status === 'paid' && /^Paid till \d+ \w{3}$/.test(aDetail.membership.label) && aDetail.startWeightKg === 92.4 && aDetail.planName === 'Monthly' && aDetail.bmi > 29, JSON.stringify([aDetail.membership, aDetail.startWeightKg, aDetail.planName, aDetail.bmi]));
ok('custom fee shows as the Custom plan', (await call('GET', `/members/${nId}`, ownerB)).data.planName === 'Custom');
const list = (await call('GET', '/members', ownerB)).data;
ok('member list rows carry the membership state', list.find((m) => m.name === 'Divya Krishnan').membership.label === 'Overdue 14d' && list.find((m) => m.name === 'Noor Mohammed').membership.label === 'Due in 2d' && list.find((m) => m.name === 'Thiruppathi').membership.status === 'not_set');
ok('fee=not_set filters the list', (await call('GET', '/members?fee=not_set', ownerB)).data.map((m) => m.name).join() === 'Thiruppathi');
const dir = (await call('GET', '/members/directory', ownerB)).data;
ok('directory counts members by membership state', dir.counts.all === 4 && dir.counts.paid === 1 && dir.counts.overdue === 1 && dir.counts.due_soon === 1 && dir.counts.not_set === 1 && dir.shown === 4, JSON.stringify(dir.counts));
const dA = dir.members.find((m) => m.name === 'Arjun Mehta');
ok('directory row: trainer, diet, weights, activity', dA.trainerName === 'Priya Raman' && dA.dietLabel === 'Non-veg' && dA.weights.currentKg === 92.4 && dA.weights.targetKg === 80 && dA.weights.idealKg > 60 && dA.activity.workoutsPlanned === 0 && dA.activity.lastWorkoutDaysAgo === null && dA.activity.days === 14, JSON.stringify(dA));
ok('directory filter by membership', (await call('GET', '/members/directory?membership=overdue', ownerB)).data.members.map((m) => m.name).join() === 'Divya Krishnan');
ok('directory search by name and by phone digits', (await call('GET', '/members/directory?q=arjun', ownerB)).data.shown === 1 && (await call('GET', `/members/directory?q=${phone(12)}`, ownerB)).data.members[0]?.name === 'Divya Krishnan');
ok('directory filter by trainer and by unassigned', (await call('GET', `/members/directory?trainerId=${trB.data.staff.id}`, ownerB)).data.shown === 2 && (await call('GET', '/members/directory?unassigned=true', ownerB)).data.shown === 2);
ok('a bad window is refused', (await call('GET', '/members/directory?days=5', ownerB)).status === 400);
ok('trainers cannot read the directory of other trainers', (await call('GET', '/members/directory', trainerB)).data.shown === 2);
await call('POST', '/public/invites/accept', null, { token: arjun.data.inviteToken, password: PASS });
const memberB = (await call('POST', '/auth/sign-in', null, { phone: phone(11), password: PASS })).data.accessToken;
ok('members cannot open the directory, progress or the Business page', (await call('GET', '/members/directory', memberB)).status === 403 && (await call('GET', `/members/${aId}/progress`, memberB)).status === 403 && (await call('GET', '/reports/business', memberB)).status === 403);

console.log('\n-- Figma parity: body and goal, payments');
const goal = await call('PUT', `/members/${aId}/goal`, ownerB, { goal: 'Lose weight', startWeightKg: 92.4, idealWeightKg: 66.6, targetWeightKg: 80 });
ok('body and goal dialog saves goal, start, ideal (decimal) and target', goal.status === 200 && goal.data.idealWeightKg === 66.6 && goal.data.startWeightKg === 92.4 && goal.data.goal === 'Lose weight', JSON.stringify(goal.data));
await call('POST', `/members/${aId}/weights`, ownerB, { onDate: date(-20), weightKg: 89 });
await call('POST', `/members/${aId}/weights`, ownerB, { onDate: date(-10), weightKg: 88.1 });
await call('POST', `/members/${aId}/weights`, ownerB, { onDate: date(-5), weightKg: 87.1 });
const pay1 = await call('POST', `/members/${dId}/payments`, ownerB, { amountPaise: 280000, method: 'upi', paidOn: date(-1), paidThrough: date(-2) });
ok('a paid-through date before the payment date is refused', pay1.status === 400 && /on or after/.test(JSON.stringify(pay1.data)));
const pay2 = await call('POST', `/members/${dId}/payments`, ownerB, { amountPaise: 280000, method: 'upi', paidThrough: date(30), feePlanId: monthly.id });
ok('payment with an explicit paid-through date', pay2.status === 201 && pay2.data.paidUntil === date(30), JSON.stringify(pay2.data));
const dDetail = (await call('GET', `/members/${dId}`, ownerB)).data;
ok('payment history carries the plan name and the member is paid again', dDetail.payments[0].planName === 'Monthly' && dDetail.membership.status === 'paid');
ok('a payment needs months, a plan or a paid-through date', (await call('POST', `/members/${nId}/payments`, ownerB, { amountPaise: 100, method: 'cash' })).status === 400);
const sai = await mk('Sai Bro', 16, { customFeePaise: 500000, joinedOn: date(-3) });
ok('payment for a custom-fee member via a paid-through date', (await call('POST', `/members/${sai.data.member.id}/payments`, ownerB, { amountPaise: 500000, method: 'cash', paidThrough: date(31) })).status === 201 && (await call('GET', `/members/${sai.data.member.id}`, ownerB)).data.membership.status === 'paid');

console.log('\n-- Figma parity: the day plan (meals, workout, note)');
const day0 = date(0), day1 = date(1);
const dayPlan = await call('PUT', `/members/${aId}/plan/${day0}`, ownerB, { meals: [{ slot: 1, description: 'Ragi dosa x2, sambar', calories: 340, proteinG: 12.5 }, { slot: 3, description: 'Millet pongal', calories: 480 }], workout: { title: 'Legs', details: 'Squat | 4 × 10\nLeg press | 3 × 12', note: 'Warm up first' } });
ok('save day writes meals and workout together (204)', dayPlan.status === 204);
const planView = (await call('GET', `/members/${aId}/plan?from=${day0}&to=${day1}`, ownerB)).data.days[0];
ok('plan shows decimal protein and the workout note', planView.meals.length === 2 && planView.meals[0].proteinG === 12.5 && planView.workout.note === 'Warm up first' && planView.workout.title === 'Legs', JSON.stringify(planView));
ok('a duplicate meal slot is refused', (await call('PUT', `/members/${aId}/plan/${day1}`, ownerB, { meals: [{ slot: 1, description: 'a' }, { slot: 1, description: 'b' }], workout: null })).status === 400);
ok('save day with no workout clears it', (await call('PUT', `/members/${aId}/plan/${day1}`, ownerB, { meals: [{ slot: 2, description: 'Fruit' }], workout: null })).status === 204);
const cp = await call('POST', `/members/${aId}/plan/copy`, ownerB, { fromDate: day0, toDates: [date(2)] });
ok('copying a day carries the note', cp.data.copied.length === 1 && (await call('GET', `/members/${aId}/plan?from=${date(2)}&to=${date(2)}`, ownerB)).data.days[0].workout.note === 'Warm up first');
const planBefore = await call('GET', `/coaching/trainers?days=14`, ownerB);
ok('trainer performance knows when plans were last written', planBefore.data.trainers.find((t) => t.name === 'Priya Raman').lastPlannedAt !== null && planBefore.data.trainers.find((t) => t.name === 'Priya Raman').lastPlannedDaysAgo === 0 && planBefore.data.scoreWeights.plansReady === 35, JSON.stringify(planBefore.data.trainers[0]));
ok('a trainer who never planned has no last-planned date', planBefore.data.trainers.find((t) => t.name === 'Karthik Selvam').lastPlannedAt === null);

console.log('\n-- Figma parity: weekly diet templates');
const veg = (desc) => ({ slot: 1, description: desc, calories: 340 });
const dietWeek = (monMeals) => ({ mon: monMeals, tue: [], wed: [], thu: [], fri: [], sat: [], sun: [] });
const dp = await call('POST', '/library/diet-plans', ownerB, { name: 'Muscle gain (e2e)', weeks: { veg: dietWeek([veg('Ragi dosa x2, sambar'), { slot: 2, description: 'Greek yogurt', calories: 140, proteinG: 10.5 }]), non_veg: dietWeek([]) } });
ok('weekly diet template created', dp.status === 201 && dp.data.weeks.veg.mon.length === 2 && dp.data.weeks.non_veg.mon.length === 0 && dp.data.name === 'Muscle gain (e2e)', JSON.stringify(dp.data).slice(0, 200));
ok('weekly templates are listed', (await call('GET', '/library/diet-plans', ownerB)).data.some((t) => t.id === dp.data.id));
ok('the same template is in the older library listing', (await call('GET', '/library', ownerB)).data.dietTemplates.some((t) => t.id === dp.data.id && t.weeks.veg.mon.length === 2));
ok('older one-day templates show up as weeks', (await call('GET', '/library/diet-plans', ownerB)).data.some((t) => t.weeks.veg.sun.length > 0 || t.weeks.non_veg.sun.length > 0));
ok('a duplicate slot in a day is refused', (await call('POST', '/library/diet-plans', ownerB, { name: 'Bad', weeks: { veg: dietWeek([veg('a'), veg('b')]), non_veg: dietWeek([]) } })).status === 400);
ok('a template needs a name and both diets', (await call('POST', '/library/diet-plans', ownerB, { name: '', weeks: { veg: dietWeek([]), non_veg: dietWeek([]) } })).status === 400 && (await call('POST', '/library/diet-plans', ownerB, { name: 'x', weeks: { veg: dietWeek([]) } })).status === 400);
const dpUp = await call('PATCH', `/library/diet-plans/${dp.data.id}`, ownerB, { name: 'Muscle gain', weeks: { veg: dietWeek([veg('Ragi dosa x2, sambar')]), non_veg: dietWeek([{ slot: 1, description: 'Egg bhurji', calories: 300 }]) } });
ok('template renamed and meals changed', dpUp.status === 200 && dpUp.data.name === 'Muscle gain' && dpUp.data.weeks.non_veg.mon[0].description === 'Egg bhurji');
const monday = nextDow(1), tuesday = nextDow(2);
const ap = await call('POST', `/members/${aId}/plan/apply-template`, ownerB, { templateId: dp.data.id, startDate: monday, overwrite: true });
ok("a weekly template applies the weekday's meals in the member's own diet (non-veg for Arjun)", ap.status === 200 && ap.data.applied.length === 1 && (await call('GET', `/members/${aId}/plan?from=${monday}&to=${monday}`, ownerB)).data.days[0].meals[0].description === 'Egg bhurji', JSON.stringify(ap.data));
const ap2 = await call('POST', `/members/${aId}/plan/apply-template`, ownerB, { templateId: dp.data.id, startDate: monday, overwrite: true, variant: 'veg' });
ok('the variant can be chosen', ap2.status === 200 && (await call('GET', `/members/${aId}/plan?from=${monday}&to=${monday}`, ownerB)).data.days[0].meals[0].description === 'Ragi dosa x2, sambar');
const ap3 = await call('POST', `/members/${aId}/plan/apply-template`, ownerB, { templateId: dp.data.id, startDate: tuesday, variant: 'veg' });
ok('a weekday with no meals is refused with the console wording', ap3.status === 400 && /no meals for the selected weekday/.test(JSON.stringify(ap3.data)), JSON.stringify(ap3.data));
ok('a weekly template can be deleted through the library route', (await call('DELETE', `/library/diet-templates/${dp.data.id}`, ownerB)).status === 204);
ok('trainers can write weekly templates', (await call('POST', '/library/diet-plans', trainerB, { name: 'T', weeks: { veg: dietWeek([veg('x')]), non_veg: dietWeek([]) } })).status === 201);

console.log('\n-- Figma parity: workouts and week templates');
const wlist = (await call('GET', '/library', ownerB)).data.workouts;
ok('starter workouts have focus, minutes and exercise sequences', wlist.length >= 7 && wlist.every((w) => w.goal && w.minutes && w.exercises.length > 0 && w.exercises[0].name && w.exercises[0].prescription) && wlist.some((w) => w.name === 'Lower body + incline walk'));
const nw = await call('POST', '/library/workouts', ownerB, { name: 'Legs day (e2e)', goal: 'Muscle gain', minutes: 60, exercises: [{ name: 'Back squat', prescription: '5 × 5' }, { name: 'Calf raise', prescription: '4 × 15' }] });
ok('workout with exercises writes the text lines too', nw.status === 201 && nw.data.exercises.length === 2 && nw.data.details === 'Back squat | 5 × 5\nCalf raise | 4 × 15' && nw.data.minutes === 60, JSON.stringify(nw.data));
ok('renaming keeps the exercises and details', (await call('PATCH', `/library/workouts/${nw.data.id}`, ownerB, { name: 'Legs day' })).data.exercises.length === 2);
const upd = await call('PATCH', `/library/workouts/${nw.data.id}`, ownerB, { exercises: [{ name: 'Leg press', prescription: '4 × 12' }], goal: 'Strength', minutes: 45 });
ok('changing exercises rewrites the details', upd.data.details === 'Leg press | 4 × 12' && upd.data.goal === 'Strength' && upd.data.minutes === 45);
ok('old-style details edits update the exercise list', (await call('PATCH', `/library/workouts/${nw.data.id}`, ownerB, { details: 'Squat 4x10\nPlank 3x40 s' })).data.exercises.map((e) => `${e.name}/${e.prescription}`).join() === 'Squat/4x10,Plank/3x40 s');
const old = await call('POST', '/library/workouts', ownerB, { name: 'Old style', details: 'Deadlift 5x5\nStretch' });
ok('old-style create gets an exercise list', old.data.exercises.length === 2 && old.data.exercises[0].name === 'Deadlift' && old.data.exercises[0].prescription === '5x5');
ok('exercises need a sequence value', (await call('POST', '/library/workouts', ownerB, { name: 'Bad', exercises: [{ name: 'Squat', prescription: '' }] })).status === 400);
ok('a workout name is required', (await call('POST', '/library/workouts', ownerB, { name: ' ', exercises: [{ name: 'a', prescription: 'b' }] })).status === 400);
const ww = (await call('GET', '/library/workout-weeks', ownerB)).data;
ok('starter week templates exist with seven days', ww.length >= 2 && ww.every((w) => w.days.length === 7 && w.scheduledDays >= 5));
const week1 = await call('POST', '/library/workout-weeks', ownerB, { name: 'My week', days: [nw.data.id, null, nw.data.id, null, null, null, null] });
ok('week template created', week1.status === 201 && week1.data.scheduledDays === 2, JSON.stringify(week1.data));
ok('a week needs seven days and library workouts', (await call('POST', '/library/workout-weeks', ownerB, { name: 'x', days: [null, null] })).status === 400 && (await call('POST', '/library/workout-weeks', ownerB, { name: 'x', days: [uuidZero(), null, null, null, null, null, null] })).status === 400);
ok('week template edited', (await call('PATCH', `/library/workout-weeks/${week1.data.id}`, ownerB, { name: 'My week 2' })).data.name === 'My week 2');
ok('deleting a workout clears its days in week templates', (await call('DELETE', `/library/workouts/${nw.data.id}`, ownerB)).status === 204 && (await call('GET', '/library/workout-weeks', ownerB)).data.find((w) => w.id === week1.data.id).scheduledDays === 0);
ok('week template deleted', (await call('DELETE', `/library/workout-weeks/${week1.data.id}`, ownerB)).status === 204 && (await call('DELETE', `/library/workout-weeks/${week1.data.id}`, ownerB)).status === 404);
ok("gym A cannot see gym B's week templates", !(await call('GET', '/library/workout-weeks', ownerA)).data.some((w) => w.name.startsWith('My week')));
ok('gym A cannot edit gym B facilities or profile', (await call('PATCH', `/facilities/${f1.data.id}`, ownerA, { quantity: 9 })).status === 404);

console.log('\n-- Figma parity: client and trainer performance, progress');
const doneWorkout = await call('PUT', `/members/${aId}/marks/${day0}/workout`, ownerB, { status: 'done' });
await call('PUT', `/members/${aId}/marks/${day0}/meals/1`, ownerB, { status: 'had' });
const cperf = (await call('GET', '/coaching/clients?days=14', ownerB)).data;
const cA = cperf.clients.find((c) => c.name === 'Arjun Mehta');
ok('client performance rows: label, goal, workouts, weights, target, next 3 days', cA.coachingLabel && cA.goal === 'Lose weight' && cA.workoutsDone === 1 && cA.workoutsPlanned >= 1 && cA.currentWeightKg === 87.1 && cA.weightChangeKg === -1 && cA.target.percent > 30 && cA.target.remainingKg === 7.1 && cA.nextDays.of === 3 && cA.nextDays.planned >= 1 && cA.membership.status === 'paid' && cA.lastWorkoutDaysAgo === 0, JSON.stringify(cA));
ok('client performance totals: label counts and adherence', Object.keys(cperf.labelCounts).join() === 'On track,Needs attention,At risk,Getting started' && cperf.adherence.workoutsDone !== undefined && cperf.adherence.mealsHad !== undefined, JSON.stringify(cperf.labelCounts));
ok('client roster can show unassigned clients only', (await call('GET', '/coaching/clients?days=14&unassigned=true', ownerB)).data.clients.every((c) => c.trainerId === null));
const rem = await call('POST', `/members/${aId}/reminders`, ownerB, { message: 'Hi Arjun, a quick reminder to check your workout plan for the week.', topic: 'workouts' });
const remPay = await call('POST', `/members/${dId}/reminders`, ownerB, { message: 'Hi Divya, a quick reminder to review your gym membership payment.', topic: 'payment' });
ok('reminders can carry a topic', rem.status === 201 && remPay.status === 201 && remPay.data.topic === 'payment');
ok('a bad reminder topic is refused', (await call('POST', `/members/${aId}/reminders`, ownerB, { message: 'x', topic: 'spam' })).status === 400);
const prog = (await call('GET', `/members/${aId}/progress`, ownerB)).data;
ok('progress: consistency, month, body and weights', prog.consistency.workoutsDone === 1 && prog.consistency.currentStreak === 1 && prog.consistency.lastWorkoutDaysAgo === 0 && prog.month.workoutsDone >= 0 && prog.month.skippedMeals !== undefined && prog.body.startKg === 92.4 && prog.body.currentKg === 87.1 && prog.body.targetKg === 80 && prog.body.progress.direction === 'lost' && prog.body.progress.percent === 43 && prog.body.progress.remainingKg === 7.1 && prog.weights.length === 4 && prog.weights[0].onDate < prog.weights[3].onDate, JSON.stringify(prog).slice(0, 600));
ok('progress for a chosen month', (await call('GET', `/members/${aId}/progress?month=2020-01`, ownerB)).data.month.label === 'January 2020' && (await call('GET', `/members/${aId}/progress?month=2020-13`, ownerB)).status === 400);
ok('progress is not open to other gyms or to the member route', (await call('GET', `/members/${aId}/progress`, ownerA)).status === 404);

console.log('\n-- Figma parity: the Business page');
const biz = await call('GET', '/reports/business', ownerB);
const b = biz.data;
ok('business: six calendar months, zero filled', biz.status === 200 && b.collections.months.length === 6 && b.collections.months[5].month === date(0).slice(0, 7) && b.collections.months[0].previousMonthPaise === null && b.collections.months[0].changePercent === null, JSON.stringify(b.collections.months));
ok('business: this month holds the payments recorded here', b.kpis.feesCollected.totalPaise === 280000 + 500000 && b.collections.months[5].totalPaise === 780000 && b.kpis.feesCollected.label === b.collections.months[5].label, JSON.stringify(b.kpis.feesCollected));
ok('business: active members, new this month', b.kpis.activeMembers.total === 5 && b.kpis.activeMembers.newThisMonth >= 2 && b.kpis.activeMembers.atRisk >= 0);
ok('business: overdue and renewals KPIs', b.kpis.overdue.members === 0 && b.kpis.renewals.windowDays === 7 && b.kpis.renewals.members === 1 && b.kpis.renewals.totalPaise === 500000, JSON.stringify([b.kpis.overdue, b.kpis.renewals]));
ok('business: payments to collect list', b.paymentsToCollect.items.length === 1 && b.paymentsToCollect.items[0].name === 'Noor Mohammed' && b.paymentsToCollect.items[0].planName === 'Custom' && b.paymentsToCollect.items[0].amountPaise === 500000 && b.paymentsToCollect.items[0].label === 'Due in 2d' && b.paymentsToCollect.items[0].state === 'due_soon' && b.paymentsToCollect.notSetMembers === 1, JSON.stringify(b.paymentsToCollect));
ok('business: trainer ranking with completion and away reminders', b.trainers.length === 2 && b.trainers[0].score !== null && 'workoutPercent' in b.trainers[0] && 'awayClientsReminded' in b.trainers[0], JSON.stringify(b.trainers));
ok('business: at-risk list shape', b.atRisk.members.every((m) => m.name && 'daysSinceWorkout' in m && 'reminded' in m && m.suggestedMessage.startsWith('Hi ')));
const late = await mk('Meera Iyer', 15, { paidUntil: date(-7), customFeePaise: 280000, joinedOn: date(-30) });
await call('POST', `/members/${late.data.member.id}/reminders`, ownerB, { message: 'pay please', topic: 'payment' });
const biz2 = (await call('GET', '/reports/business', ownerB)).data;
ok('business: overdue member with amount, label and reminded flag', biz2.kpis.overdue.members === 1 && biz2.kpis.overdue.totalPaise === 280000 && biz2.paymentsToCollect.items[0].label === 'Overdue 7d' && biz2.paymentsToCollect.items[0].state === 'overdue' && biz2.paymentsToCollect.items[0].reminded === true && biz2.paymentsToCollect.items[1].reminded === false, JSON.stringify(biz2.paymentsToCollect.items));
ok('business: a trainer cannot open the Business page', (await call('GET', '/reports/business', trainerB)).status === 403);
ok('business: needs a sign-in', (await call('GET', '/reports/business', null)).status === 401);

}

console.log('\n-- lifecycle effects');
ok('member login off blocks sign-in', (await call('PUT', `/members/${mid}/login`, ownerA, { enabled: false })).status === 204 && (await call('GET', '/me/today', member)).status === 401);
await call('PUT', `/members/${mid}/login`, ownerA, { enabled: true });
ok('login back on works with the same token', (await call('GET', '/me/today', member)).status === 200);
await call('PATCH', `/staff/${tr.data.staff.id}`, ownerA, { active: false });
const unassigned = (await call('GET', '/members?unassigned=true', ownerA)).data;
ok('removed trainer: clients stay, unassigned', unassigned.length === 3, String(unassigned.length));
ok('removed trainer is locked out', (await call('GET', '/members', trainer)).status === 401);
await call('POST', `/platform/gyms/${A.tenantId}/suspend`, admin, { reason: 'e2e test' });
ok('suspended gym: owner token refused', (await call('GET', '/members', ownerA)).status === 401);
ok('suspended gym: cannot sign in', (await call('POST', '/auth/sign-in', null, { phone: phone(1), password: PASS })).status === 401);
console.log(`\n${failures ? failures + ' FAILED' : 'ALL PASSED'}`);
process.exit(failures ? 1 : 0);
