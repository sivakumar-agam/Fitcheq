CREATE TABLE "fitcheq"."deletion_requests" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"role" text NOT NULL,
	"profile_id" uuid,
	"person_name" text NOT NULL,
	"reason" text,
	"status" text DEFAULT 'open' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"resolved_at" timestamp with time zone
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."facilities" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"status" text DEFAULT 'working' NOT NULL,
	"notes" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."gym_posts" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"kind" text NOT NULL,
	"title" text NOT NULL,
	"body" text DEFAULT '' NOT NULL,
	"event_on" date,
	"created_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."gym_profile" (
	"tenant_id" uuid PRIMARY KEY,
	"phone" text,
	"address" text,
	"about" text,
	"hours" jsonb,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD COLUMN "target_weight_kg" real;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD COLUMN "consent_at" timestamp with time zone;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD COLUMN "consent_version" text;--> statement-breakpoint
CREATE INDEX "deletion_requests_tenant_idx" ON "fitcheq"."deletion_requests" ("tenant_id","status");--> statement-breakpoint
CREATE INDEX "facilities_tenant_idx" ON "fitcheq"."facilities" ("tenant_id");--> statement-breakpoint
CREATE INDEX "gym_posts_tenant_idx" ON "fitcheq"."gym_posts" ("tenant_id","created_at");--> statement-breakpoint
ALTER TABLE "fitcheq"."deletion_requests" ADD CONSTRAINT "deletion_requests_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."deletion_requests" ADD CONSTRAINT "deletion_requests_user_id_users_id_fkey" FOREIGN KEY ("user_id") REFERENCES "fitcheq"."users"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."facilities" ADD CONSTRAINT "facilities_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."gym_posts" ADD CONSTRAINT "gym_posts_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."gym_posts" ADD CONSTRAINT "gym_posts_created_by_users_id_fkey" FOREIGN KEY ("created_by") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."gym_profile" ADD CONSTRAINT "gym_profile_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
-- The new gym tables follow the same isolation as the rest: the gym role sees one gym's rows only.
GRANT SELECT, INSERT, UPDATE, DELETE ON fitcheq.gym_profile, fitcheq.facilities, fitcheq.gym_posts, fitcheq.deletion_requests TO fitcheq_app;
--> statement-breakpoint
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['gym_profile','facilities','gym_posts','deletion_requests'] LOOP
    EXECUTE format('ALTER TABLE fitcheq.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('DROP POLICY IF EXISTS tenant_isolation ON fitcheq.%I', t);
    EXECUTE format(
      'CREATE POLICY tenant_isolation ON fitcheq.%I TO fitcheq_app USING (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid) WITH CHECK (tenant_id = nullif(current_setting(''app.tenant_id'', true), '''')::uuid)',
      t);
  END LOOP;
END $$;
