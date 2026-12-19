-- The gym role gets no direct access to the users table (it holds password hashes). It may only call this
-- function, which finds or creates a person by mobile number and returns the id, never anything else.
REVOKE ALL ON fitcheq.users FROM fitcheq_app;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION fitcheq.ensure_user(p_phone text, p_name text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path = fitcheq, pg_temp AS $$
DECLARE uid uuid;
BEGIN
  INSERT INTO fitcheq.users (phone, name) VALUES (p_phone, p_name) ON CONFLICT (phone) DO NOTHING;
  SELECT id INTO uid FROM fitcheq.users WHERE phone = p_phone;
  RETURN uid;
END $$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION fitcheq.ensure_user(text, text) FROM PUBLIC;
--> statement-breakpoint
GRANT EXECUTE ON FUNCTION fitcheq.ensure_user(text, text) TO fitcheq_app;
