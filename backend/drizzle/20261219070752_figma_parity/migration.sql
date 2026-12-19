CREATE TABLE "fitcheq"."workout_week_templates" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"days" jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "fitcheq"."diet_templates" ADD COLUMN "weeks" jsonb;--> statement-breakpoint
ALTER TABLE "fitcheq"."facilities" ADD COLUMN "category" text DEFAULT 'Amenities' NOT NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."facilities" ADD COLUMN "quantity" integer DEFAULT 1 NOT NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."facilities" ADD COLUMN "state" text DEFAULT 'in_service' NOT NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_plan_items" ADD COLUMN "planned_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD COLUMN "start_weight_kg" real;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD COLUMN "custom_fee_paise" bigint;--> statement-breakpoint
ALTER TABLE "fitcheq"."reminders" ADD COLUMN "topic" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."staff" ADD COLUMN "experience_years" integer;--> statement-breakpoint
ALTER TABLE "fitcheq"."staff" ADD COLUMN "certification" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."staff" ADD COLUMN "floor_hours" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."users" ADD COLUMN "job_title" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_library" ADD COLUMN "goal" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_library" ADD COLUMN "minutes" integer;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_library" ADD COLUMN "exercises" jsonb;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_plans" ADD COLUMN "note" text;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_plans" ADD COLUMN "planned_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_plan_items" ALTER COLUMN "protein_g" SET DATA TYPE real USING "protein_g"::real;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ALTER COLUMN "ideal_weight_kg" SET DATA TYPE real USING "ideal_weight_kg"::real;--> statement-breakpoint
CREATE INDEX "workout_week_templates_idx" ON "fitcheq"."workout_week_templates" ("tenant_id");--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_week_templates" ADD CONSTRAINT "workout_week_templates_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;
--> statement-breakpoint
-- The new gym table follows the same isolation as the rest: the gym role sees one gym's rows only.
GRANT SELECT, INSERT, UPDATE, DELETE ON fitcheq.workout_week_templates TO fitcheq_app;
--> statement-breakpoint
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['workout_week_templates'] LOOP
    EXECUTE format('ALTER TABLE fitcheq.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON fitcheq.%I', t);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON fitcheq.%I TO fitcheq_app USING (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid) WITH CHECK (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid)',
      t);
  END LOOP;
END $$;
--> statement-breakpoint
-- Facilities that were already marked as under repair keep that state in the new, fuller column.
UPDATE fitcheq.facilities SET state = 'under_repair' WHERE status = 'under_repair';
