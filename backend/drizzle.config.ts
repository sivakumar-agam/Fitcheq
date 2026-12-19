import { defineConfig } from 'drizzle-kit';

export default defineConfig({
  dialect: 'postgresql',
  schema: './src/db/schema.ts',
  out: './drizzle',
  schemaFilter: ['fitcheq'],
  migrations: { schema: 'fitcheq', table: '__migrations' },
  dbCredentials: { url: process.env.DATABASE_URL! },
});
