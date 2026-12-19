-- Gym requests run as the low-privilege role `fitcheq_app` (SET LOCAL ROLE inside a transaction that
-- also sets app.tenant_id). Row-level security then limits that role to one gym's rows, so a mistake
-- in a query cannot reach another gym. The platform code connects as the table owner and is exempt.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'fitcheq_app') THEN
    CREATE ROLE fitcheq_app NOLOGIN NOBYPASSRLS;
  END IF;
END $$;
--> statement-breakpoint
GRANT fitcheq_app TO CURRENT_USER;
--> statement-breakpoint
GRANT USAGE ON SCHEMA fitcheq TO fitcheq_app;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON
  fitcheq.staff, fitcheq.fee_plans, fitcheq.members, fitcheq.weight_entries, fitcheq.member_payments,
  fitcheq.meal_plan_items, fitcheq.meal_logs, fitcheq.workout_plans, fitcheq.workout_logs,
  fitcheq.workout_library, fitcheq.diet_templates, fitcheq.reminders, fitcheq.member_counters,
  fitcheq.user_assignments
  TO fitcheq_app;
--> statement-breakpoint
GRANT SELECT ON fitcheq.branches TO fitcheq_app;
--> statement-breakpoint
-- The shared users table holds password hashes: the gym role may only look up an id by phone and add a person.
GRANT SELECT (id, phone), INSERT (phone, name) ON fitcheq.users TO fitcheq_app;
--> statement-breakpoint
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'staff','fee_plans','members','weight_entries','member_payments','meal_plan_items','meal_logs',
    'workout_plans','workout_logs','workout_library','diet_templates','reminders','member_counters',
    'user_assignments','branches'
  ] LOOP
    EXECUTE format('ALTER TABLE fitcheq.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON fitcheq.%I', t);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON fitcheq.%I TO fitcheq_app USING (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid) WITH CHECK (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid)',
      t);
  END LOOP;
END $$;
