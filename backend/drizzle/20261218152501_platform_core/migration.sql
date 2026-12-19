CREATE SCHEMA IF NOT EXISTS "fitcheq";
--> statement-breakpoint
CREATE TABLE "fitcheq"."app_configs" (
	"app" text,
	"platform" text,
	"latest_version" text DEFAULT '1.0.0' NOT NULL,
	"recommended_version" text DEFAULT '1.0.0' NOT NULL,
	"min_supported_version" text DEFAULT '1.0.0' NOT NULL,
	"store_url" text DEFAULT '' NOT NULL,
	"update_message" text DEFAULT 'A new version is available.' NOT NULL,
	"release_notes" text DEFAULT '' NOT NULL,
	"maintenance_enabled" boolean DEFAULT false NOT NULL,
	"maintenance_message" text DEFAULT '' NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "app_configs_pkey" PRIMARY KEY("app","platform")
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."audit_log" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"actor_id" uuid,
	"actor_name" text NOT NULL,
	"action" text NOT NULL,
	"target_type" text NOT NULL,
	"target_id" text,
	"tenant_id" uuid,
	"summary" text NOT NULL,
	"data" jsonb,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."branches" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"name" text NOT NULL,
	"address" text,
	"city" text,
	"phone" text,
	"is_primary" boolean DEFAULT false NOT NULL,
	"active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."invoice_counters" (
	"financial_year" text PRIMARY KEY,
	"last_number" integer DEFAULT 0 NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."platform_admins" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"email" text NOT NULL UNIQUE,
	"name" text NOT NULL,
	"password_hash" text NOT NULL,
	"role" text DEFAULT 'support' NOT NULL,
	"active" boolean DEFAULT true NOT NULL,
	"last_login_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."platform_settings" (
	"key" text PRIMARY KEY,
	"value" jsonb NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."saas_invoices" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"number" text NOT NULL UNIQUE,
	"tenant_id" uuid NOT NULL,
	"plan_name" text NOT NULL,
	"cycle" text NOT NULL,
	"period_start" date NOT NULL,
	"period_end" date NOT NULL,
	"subtotal_paise" bigint NOT NULL,
	"tax_percent" integer NOT NULL,
	"tax_paise" bigint NOT NULL,
	"total_paise" bigint NOT NULL,
	"status" text DEFAULT 'open' NOT NULL,
	"issued_on" date NOT NULL,
	"due_on" date NOT NULL,
	"paid_at" timestamp with time zone,
	"payment_method" text,
	"payment_reference" text,
	"recorded_by" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."saas_plans" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"code" text NOT NULL UNIQUE,
	"name" text NOT NULL,
	"description" text DEFAULT '' NOT NULL,
	"status" text DEFAULT 'draft' NOT NULL,
	"is_public" boolean DEFAULT true NOT NULL,
	"sort_order" integer DEFAULT 0 NOT NULL,
	"monthly_price_paise" bigint NOT NULL,
	"setup_fee_paise" bigint DEFAULT 0 NOT NULL,
	"cycle_discounts" jsonb DEFAULT '{}' NOT NULL,
	"trial_days" integer DEFAULT 14 NOT NULL,
	"max_members" integer,
	"max_branches" integer,
	"max_staff" integer,
	"features" jsonb DEFAULT '[]' NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."subscription_events" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL,
	"from_state" text,
	"to_state" text NOT NULL,
	"reason" text NOT NULL,
	"actor" text NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."subscriptions" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"tenant_id" uuid NOT NULL UNIQUE,
	"plan_id" uuid NOT NULL,
	"state" text NOT NULL,
	"cycle" text DEFAULT 'monthly' NOT NULL,
	"cycle_price_paise" bigint NOT NULL,
	"trial_ends_on" date,
	"current_period_start" date,
	"current_period_end" date,
	"past_due_since" date,
	"grace_ends_on" date,
	"cancelled_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."tenants" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"name" text NOT NULL,
	"slug" text NOT NULL UNIQUE,
	"status" text DEFAULT 'pending_approval' NOT NULL,
	"legal_name" text,
	"gstin" text,
	"phone" text,
	"email" text,
	"address" text,
	"city" text,
	"state" text,
	"timezone" text DEFAULT 'Asia/Kolkata' NOT NULL,
	"source" text DEFAULT 'admin' NOT NULL,
	"notes" text,
	"status_reason" text,
	"approved_at" timestamp with time zone,
	"suspended_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."user_assignments" (
	"user_id" uuid,
	"tenant_id" uuid,
	"role" text,
	"active" boolean DEFAULT true NOT NULL,
	"invite_token_hash" text,
	"invite_expires_at" timestamp with time zone,
	"accepted_at" timestamp with time zone,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	CONSTRAINT "user_assignments_pkey" PRIMARY KEY("user_id","tenant_id","role")
);
--> statement-breakpoint
CREATE TABLE "fitcheq"."users" (
	"id" uuid PRIMARY KEY DEFAULT gen_random_uuid(),
	"phone" text NOT NULL UNIQUE,
	"name" text NOT NULL,
	"email" text,
	"password_hash" text,
	"active" boolean DEFAULT true NOT NULL,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE INDEX "audit_log_created_idx" ON "fitcheq"."audit_log" ("created_at");--> statement-breakpoint
CREATE INDEX "audit_log_tenant_idx" ON "fitcheq"."audit_log" ("tenant_id","created_at");--> statement-breakpoint
CREATE INDEX "branches_tenant_idx" ON "fitcheq"."branches" ("tenant_id");--> statement-breakpoint
CREATE INDEX "saas_invoices_tenant_idx" ON "fitcheq"."saas_invoices" ("tenant_id","issued_on");--> statement-breakpoint
CREATE UNIQUE INDEX "saas_invoices_period_uq" ON "fitcheq"."saas_invoices" ("tenant_id","period_start") WHERE status <> 'void';--> statement-breakpoint
CREATE INDEX "subscription_events_tenant_idx" ON "fitcheq"."subscription_events" ("tenant_id","created_at");--> statement-breakpoint
CREATE INDEX "subscriptions_state_idx" ON "fitcheq"."subscriptions" ("state","current_period_end");--> statement-breakpoint
CREATE INDEX "tenants_status_idx" ON "fitcheq"."tenants" ("status","created_at");--> statement-breakpoint
CREATE INDEX "assignments_tenant_idx" ON "fitcheq"."user_assignments" ("tenant_id");--> statement-breakpoint
ALTER TABLE "fitcheq"."branches" ADD CONSTRAINT "branches_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."saas_invoices" ADD CONSTRAINT "saas_invoices_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."saas_invoices" ADD CONSTRAINT "saas_invoices_recorded_by_platform_admins_id_fkey" FOREIGN KEY ("recorded_by") REFERENCES "fitcheq"."platform_admins"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."subscription_events" ADD CONSTRAINT "subscription_events_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."subscriptions" ADD CONSTRAINT "subscriptions_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."subscriptions" ADD CONSTRAINT "subscriptions_plan_id_saas_plans_id_fkey" FOREIGN KEY ("plan_id") REFERENCES "fitcheq"."saas_plans"("id");--> statement-breakpoint
ALTER TABLE "fitcheq"."user_assignments" ADD CONSTRAINT "user_assignments_user_id_users_id_fkey" FOREIGN KEY ("user_id") REFERENCES "fitcheq"."users"("id") ON DELETE CASCADE;--> statement-breakpoint
ALTER TABLE "fitcheq"."user_assignments" ADD CONSTRAINT "user_assignments_tenant_id_tenants_id_fkey" FOREIGN KEY ("tenant_id") REFERENCES "fitcheq"."tenants"("id") ON DELETE CASCADE;