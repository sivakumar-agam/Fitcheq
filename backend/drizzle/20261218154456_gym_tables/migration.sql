CREATE TABLE "fitcheq"."diet_templates" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"diet_type" text NOT NULL,
	"meals" jsonb NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."fee_plans" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"months" integer NOT NULL,
	"price_paise" bigint NOT NULL,
	"active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."meal_logs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"on_date" date NOT NULL,
	"slot" integer NOT NULL,
	"status" text NOT NULL,
	"marked_by" uuid,
	"marked_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."meal_plan_items" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"on_date" date NOT NULL,
	"slot" integer NOT NULL,
	"description" text NOT NULL,
	"calories" integer,
	"protein_g" integer
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."member_counters" (
	"tenant_id" uuid PRIMARY KEY,
	"last_number" integer DEFAULT 0 NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."member_payments" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"fee_plan_id" uuid,
	"amount_paise" bigint NOT NULL,
	"paid_on" date NOT NULL,
	"method" text NOT NULL,
	"reference" text,
	"period_start" date NOT NULL,
	"period_end" date NOT NULL,
	"recorded_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."members" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"branch_id" uuid,
	"member_no" integer NOT NULL,
	"name" text NOT NULL,
	"phone" text NOT NULL,
	"email" text,
	"gender" text,
	"birth_date" date,
	"height_cm" integer,
	"ideal_weight_kg" integer,
	"goal" text,
	"diet_type" text DEFAULT 'veg' NOT NULL,
	"trainer_id" uuid,
	"fee_plan_id" uuid,
	"joined_on" date NOT NULL,
	"paid_until" date,
	"status" text DEFAULT 'active' NOT NULL,
	"notes" text,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."reminders" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"sent_by" uuid,
	"message" text NOT NULL,
	"sent_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."staff" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	"role" text NOT NULL,
	"name" text NOT NULL,
	"phone" text NOT NULL,
	"email" text,
	"speciality" text,
	"bio" text,
	"active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."weight_entries" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"on_date" date NOT NULL,
	"weight_grams" integer NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."workout_library" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"details" text DEFAULT '' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."workout_logs" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"on_date" date NOT NULL,
	"status" text NOT NULL,
	"marked_by" uuid,
	"marked_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."workout_plans" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"member_id" uuid NOT NULL,
	"on_date" date NOT NULL,
	"title" text NOT NULL,
	"details" text DEFAULT '' NOT NULL
);
--> statement-breakpoint
CREATE INDEX "diet_templates_idx" ON "fitcheq"."diet_templates" ("tenant_id");--> statement-breakpoint
CREATE INDEX "fee_plans_tenant_idx" ON "fitcheq"."fee_plans" ("tenant_id");--> statement-breakpoint
CREATE UNIQUE INDEX "meal_log_uq" ON "fitcheq"."meal_logs" ("member_id","on_date","slot");--> statement-breakpoint
CREATE UNIQUE INDEX "meal_plan_uq" ON "fitcheq"."meal_plan_items" ("member_id","on_date","slot");--> statement-breakpoint
CREATE INDEX "member_payments_idx" ON "fitcheq"."member_payments" ("tenant_id","paid_on");--> statement-breakpoint
CREATE UNIQUE INDEX "members_tenant_no_uq" ON "fitcheq"."members" ("tenant_id","member_no");--> statement-breakpoint
CREATE UNIQUE INDEX "members_tenant_user_uq" ON "fitcheq"."members" ("tenant_id","user_id");--> statement-breakpoint
CREATE INDEX "members_trainer_idx" ON "fitcheq"."members" ("tenant_id","trainer_id");--> statement-breakpoint
CREATE INDEX "reminders_member_idx" ON "fitcheq"."reminders" ("member_id","sent_at");--> statement-breakpoint
CREATE UNIQUE INDEX "staff_tenant_user_uq" ON "fitcheq"."staff" ("tenant_id","user_id");--> statement-breakpoint
CREATE UNIQUE INDEX "weight_member_date_uq" ON "fitcheq"."weight_entries" ("member_id","on_date");--> statement-breakpoint
CREATE INDEX "workout_library_idx" ON "fitcheq"."workout_library" ("tenant_id");--> statement-breakpoint
CREATE UNIQUE INDEX "workout_log_uq" ON "fitcheq"."workout_logs" ("member_id","on_date");--> statement-breakpoint
CREATE UNIQUE INDEX "workout_plan_uq" ON "fitcheq"."workout_plans" ("member_id","on_date");--> statement-breakpoint
ALTER TABLE "fitcheq"."diet_templates" ADD CONSTRAINT "diet_templates_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."fee_plans" ADD CONSTRAINT "fee_plans_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_logs" ADD CONSTRAINT "meal_logs_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_logs" ADD CONSTRAINT "meal_logs_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_logs" ADD CONSTRAINT "meal_logs_marked_by_users_id_fkey" FOREIGN KEY ("marked_by") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_plan_items" ADD CONSTRAINT "meal_plan_items_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."meal_plan_items" ADD CONSTRAINT "meal_plan_items_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."member_counters" ADD CONSTRAINT "member_counters_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."member_payments" ADD CONSTRAINT "member_payments_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."member_payments" ADD CONSTRAINT "member_payments_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."member_payments" ADD CONSTRAINT "member_payments_fee_plan_id_fee_plans_id_fkey" FOREIGN KEY ("fee_plan_id") REFERENCES "fitcheq"."fee_plans"("id") ON DELETE SET NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."member_payments" ADD CONSTRAINT "member_payments_recorded_by_users_id_fkey" FOREIGN KEY ("recorded_by") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD CONSTRAINT "members_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD CONSTRAINT "members_user_id_users_id_fkey" FOREIGN KEY ("user_id") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD CONSTRAINT "members_branch_id_branches_id_fkey" FOREIGN KEY ("branch_id") REFERENCES "fitcheq"."branches"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD CONSTRAINT "members_trainer_id_staff_id_fkey" FOREIGN KEY ("trainer_id") REFERENCES "fitcheq"."staff"("id") ON DELETE SET NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."members" ADD CONSTRAINT "members_fee_plan_id_fee_plans_id_fkey" FOREIGN KEY ("fee_plan_id") REFERENCES "fitcheq"."fee_plans"("id") ON DELETE SET NULL;--> statement-breakpoint
ALTER TABLE "fitcheq"."reminders" ADD CONSTRAINT "reminders_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."reminders" ADD CONSTRAINT "reminders_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."reminders" ADD CONSTRAINT "reminders_sent_by_users_id_fkey" FOREIGN KEY ("sent_by") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."staff" ADD CONSTRAINT "staff_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."staff" ADD CONSTRAINT "staff_user_id_users_id_fkey" FOREIGN KEY ("user_id") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."weight_entries" ADD CONSTRAINT "weight_entries_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."weight_entries" ADD CONSTRAINT "weight_entries_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_library" ADD CONSTRAINT "workout_library_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_logs" ADD CONSTRAINT "workout_logs_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_logs" ADD CONSTRAINT "workout_logs_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_logs" ADD CONSTRAINT "workout_logs_marked_by_users_id_fkey" FOREIGN KEY ("marked_by") REFERENCES "fitcheq"."users"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_plans" ADD CONSTRAINT "workout_plans_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."workout_plans" ADD CONSTRAINT "workout_plans_member_id_members_id_fkey" FOREIGN KEY ("member_id") REFERENCES "fitcheq"."members"("id") ON DELETE CASCADE;