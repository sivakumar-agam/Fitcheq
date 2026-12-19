/**
 * First-time data: the first super admin, sample plans and one configuration row per mobile app.
 * Safe to run again: it only adds what is missing and never overwrites.
 *
 *   pnpm build && node --env-file=.env dist/db/seed.js
 */
import { PasswordHasher } from '@nestjs/authentication';
import { drizzle } from 'drizzle-orm/node-postgres';
import { appConfigs, platformAdmins, saasPlans } from './schema';

async function main() {
  const email = process.env.SEED_ADMIN_EMAIL;
  const password = process.env.SEED_ADMIN_PASSWORD;
  if (!process.env.DATABASE_URL || !email || !password) {
    throw new Error('Set DATABASE_URL, SEED_ADMIN_EMAIL and SEED_ADMIN_PASSWORD in backend/.env first');
  }
  const db = drizzle({ connection: { connectionString: process.env.DATABASE_URL, ssl: { rejectUnauthorized: false }, max: 1 } });

  const admins = await db
    .insert(platformAdmins)
    .values({
      email: email.toLowerCase(),
      name: process.env.SEED_ADMIN_NAME ?? 'Super Admin',
      role: 'super_admin',
      passwordHash: await new PasswordHasher().hash(password),
    })
    .onConflictDoNothing()
    .returning({ id: platformAdmins.id });
  console.log(admins.length ? `Created super admin ${email}` : `Super admin ${email} already exists: left as is`);

  const discounts = { quarterly: 5, half_yearly: 10, annual: 20 };
  const plans = await db
    .insert(saasPlans)
    .values([
      {
        code: 'starter', name: 'Starter', sortOrder: 1, status: 'live', description: 'For a single gym getting started.',
        monthlyPricePaise: 99_900, cycleDiscounts: discounts, trialDays: 14, maxMembers: 150, maxBranches: 1, maxStaff: 5,
        features: ['Member, trainer and owner apps', 'Diet and workout plans', 'Fee tracking', 'Follow-up list'],
      },
      {
        code: 'growth', name: 'Growth', sortOrder: 2, status: 'live', description: 'For a busy gym with a full team.',
        monthlyPricePaise: 199_900, cycleDiscounts: discounts, trialDays: 14, maxMembers: 500, maxBranches: 2, maxStaff: 15,
        features: ['Everything in Starter', 'Staff roles', 'Reports', 'Push reminders'],
      },
      {
        code: 'pro', name: 'Pro', sortOrder: 3, status: 'live', description: 'For chains and large gyms.',
        monthlyPricePaise: 399_900, cycleDiscounts: discounts, trialDays: 14, maxMembers: null, maxBranches: null, maxStaff: null,
        features: ['Everything in Growth', 'Unlimited members and branches', 'Priority support'],
      },
    ])
    .onConflictDoNothing()
    .returning({ code: saasPlans.code });
  console.log(`Plans added: ${plans.map((p) => p.code).join(', ') || 'none (already present)'}`);

  const configs = await db
    .insert(appConfigs)
    .values([
      { app: 'member', platform: 'android' },
      { app: 'member', platform: 'ios' },
      { app: 'trainer', platform: 'android' },
      { app: 'trainer', platform: 'ios' },
    ])
    .onConflictDoNothing()
    .returning({ app: appConfigs.app });
  console.log(`App configurations added: ${configs.length}`);
  await db.$client.end();
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
});
