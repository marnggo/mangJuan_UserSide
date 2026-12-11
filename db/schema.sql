-- Full schema for a fresh database: main's public schema ("mangjuan-dev", the shared Mang Juan
-- project) as of 2026-11-30, generated from its catalog. Updated by hand on 2026-12-01 with main's
-- only changes since (checked column by column against main): usr_bookings.report and its two
-- checks, and usr_booking_charges without aide_id, status 'approved' or 'void', policies through the
-- booking. Migrations 011 and 013 (user_side's access) are separate files. It is the same script that rebuilt the
-- "Mang Juan User Side Testing" project as an exact mirror of main (all 969 schema facts match).
-- Includes the lookup rows (*_ref tables) and the catalogue (6 categories, 18 prices, 1 accredited
-- condo). Manongs and demo residents come from `npm run seed`.
--
-- For an EMPTY database: run it once in the Supabase SQL editor (it is one transaction). Don't edit it
-- by hand: Team 2 and the admin team change main; regenerate this file from main instead.
-- One difference from main: a teammate's personal email in the test-cleanup functions
-- (delete_test_aide, delete_test_auth_user) is replaced with test-aide@example.com here.
BEGIN;
DO $roles$ BEGIN
  -- Main's grants and policies name these roles. Created without login if the project lacks them.
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'user_side') THEN CREATE ROLE user_side NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'admin_side') THEN CREATE ROLE admin_side NOLOGIN; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'aide_side') THEN CREATE ROLE aide_side NOLOGIN; END IF;
  -- The "OWNER TO user_side" lines need the loading user to be a member of user_side. Postgres 16+ makes
  -- a role's creator one automatically; Postgres 15 (the CI image) doesn't.
  IF NOT pg_has_role(current_user, 'user_side', 'USAGE') THEN
    EXECUTE format('GRANT user_side TO %I', current_user);
  END IF;
END $roles$;
-- Main's grants on schema public (user_side=UC). user_side needs CREATE there to own the tables below.
GRANT USAGE, CREATE ON SCHEMA public TO user_side;
GRANT USAGE ON SCHEMA public TO admin_side, aide_side;
CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA public;
SET LOCAL check_function_bodies = false;
CREATE TABLE public.adm_disbursements (disbursement_id uuid NOT NULL, payroll_id uuid, aide_id uuid NOT NULL, booking_id uuid NOT NULL, grand_total numeric(12,2) NOT NULL, commission_rate numeric(5,4) NOT NULL, adjustment_fee numeric(12,2) NOT NULL, aide_gross_payment numeric(12,2) NOT NULL, payment_reference_number text, creation_date timestamp with time zone NOT NULL, processed_date timestamp with time zone, deletion_date timestamp with time zone, deleted_by uuid, disbursement_code text NOT NULL);
CREATE TABLE public.adm_employee_role_ref (employee_role citext NOT NULL);
CREATE TABLE public.adm_employees (employee_id uuid NOT NULL, employee_name text NOT NULL, employee_username text NOT NULL, employee_email citext NOT NULL, employee_role citext NOT NULL, is_active boolean NOT NULL, creation_date timestamp with time zone NOT NULL, last_login_date timestamp with time zone, last_logout_date timestamp with time zone, deletion_date timestamp with time zone, deleted_by uuid);
CREATE TABLE public.adm_payroll_status_ref (payroll_status citext NOT NULL);
CREATE TABLE public.adm_payrolls (payroll_id uuid NOT NULL, payroll_status citext NOT NULL, start_date date NOT NULL, end_date date NOT NULL, aides_paid_count integer NOT NULL, total_payment numeric(12,2) NOT NULL, creation_date timestamp with time zone NOT NULL, approval_date timestamp with time zone, approved_by uuid, deletion_date timestamp with time zone, deleted_by uuid, payroll_code text NOT NULL);
CREATE TABLE public.adm_refund_status_ref (refund_status citext NOT NULL);
CREATE TABLE public.adm_refunds (refund_id uuid NOT NULL, refund_status citext, refund_code text NOT NULL, ticket_id uuid, booking_id uuid, payment_id uuid NOT NULL, resident_id uuid NOT NULL, refund_amount numeric(12,2) NOT NULL, refund_reference_number text, refund_reason text NOT NULL, requested_by uuid, approved_by uuid, processed_by uuid, approval_date timestamp with time zone, processed_date timestamp with time zone, creation_date timestamp with time zone NOT NULL, deletion_date timestamp with time zone, deleted_by uuid);
CREATE TABLE public.adm_ticket_category_ref (ticket_category citext NOT NULL);
CREATE TABLE public.adm_ticket_notes (note_id uuid NOT NULL, ticket_id uuid NOT NULL, employee_id uuid, note text, creation_date timestamp with time zone NOT NULL, deletion_date timestamp with time zone, deleted_by uuid);
CREATE TABLE public.adm_ticket_status_ref (ticket_status citext NOT NULL);
CREATE TABLE public.adm_tickets (ticket_id uuid NOT NULL, ticket_category citext NOT NULL, ticket_status citext NOT NULL, resident_id uuid, aide_id uuid, booking_id uuid, assigned_employee_id uuid, ticket_user_type text NOT NULL, ticket_description text, receive_date timestamp with time zone NOT NULL, resolve_date timestamp with time zone, ticket_remarks text, close_date timestamp with time zone, deletion_date timestamp with time zone, deleted_by uuid, ticket_code text NOT NULL);
CREATE TABLE public.aide_aides (id uuid NOT NULL, first_name text NOT NULL, middle_name text, last_name text NOT NULL, suffix text, birthdate date NOT NULL, email text, creation_date date NOT NULL, is_active boolean NOT NULL, profile_photo_path text, last_latitude numeric, last_longitude numeric, last_location_ping timestamp without time zone, rating numeric, jobs_count integer, phone_number text NOT NULL, is_deleted boolean NOT NULL);
CREATE TABLE public.aide_aides_category (aide_id uuid NOT NULL, category_id uuid NOT NULL);
CREATE TABLE public.aide_aides_service_categories (aide_id uuid NOT NULL, service_category_id uuid NOT NULL, aide_name text, service_type text);
CREATE TABLE public.aide_booking_attachments (photo_id uuid NOT NULL, booking_id uuid NOT NULL, file_url text NOT NULL, created_at timestamp with time zone NOT NULL, attachment_type text);
CREATE TABLE public.aide_condo_distances (aide_id uuid NOT NULL, condo_building_id uuid NOT NULL, distance_meters numeric NOT NULL, origin_latitude numeric NOT NULL, origin_longitude numeric NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.aide_condominium_accreditations (aide_id uuid NOT NULL, condo_building_id uuid NOT NULL, accreditation_status text NOT NULL, accreditation_pass_code text);
CREATE TABLE public.aide_locations (aide_id uuid NOT NULL, last_latitude numeric NOT NULL, last_longitude numeric NOT NULL, last_location_ping timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.aide_service_categories (service_category_id uuid NOT NULL, name character varying(60) NOT NULL, description text NOT NULL, sort_order smallint NOT NULL, is_active boolean NOT NULL);
CREATE TABLE public.aide_service_prices (service_category_id uuid NOT NULL, service_type text NOT NULL, base_price numeric(10,2) NOT NULL);
CREATE TABLE public.daily_code_counters (prefix text NOT NULL, code_date date NOT NULL, last_val integer NOT NULL);
CREATE TABLE public.usr_booking_charges (booking_charge_id uuid NOT NULL, booking_id uuid NOT NULL, label character varying(80) NOT NULL, amount numeric(10,2) NOT NULL, status text NOT NULL, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_booking_messages (booking_message_id uuid NOT NULL, booking_id uuid NOT NULL, aide_id uuid NOT NULL, sender text NOT NULL, body character varying(500), created_at timestamp with time zone NOT NULL, message_type text NOT NULL, attachment_url text);
CREATE TABLE public.usr_booking_offers (booking_offer_id uuid NOT NULL, booking_id uuid NOT NULL, aide_id uuid NOT NULL, price numeric(10,2) NOT NULL, kind text NOT NULL, status text NOT NULL, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_booking_reviews (booking_id uuid NOT NULL, rating smallint NOT NULL, review text NOT NULL, reviewed_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_booking_status_history (booking_status_history_id uuid NOT NULL, booking_id uuid NOT NULL, from_status text, to_status text NOT NULL, changed_by_role text NOT NULL, changed_by_id uuid, changed_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_bookings (booking_id uuid NOT NULL, resident_id uuid NOT NULL, service_type text NOT NULL, booking_type text NOT NULL, status text NOT NULL, scheduled_for timestamp with time zone, description text NOT NULL, price_offer numeric(10,2), created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL, symptoms text[] NOT NULL, base_price numeric(10,2), aide_id uuid, agreed_price numeric(10,2), eta_minutes smallint, payment_method text, cancel_reason character varying(200), resident_address_id uuid NOT NULL, service_category_id uuid NOT NULL, booking_code text NOT NULL, report text);
CREATE TABLE public.usr_condominiums (condo_building_id uuid NOT NULL, name character varying(120) NOT NULL, street_number character varying(20) NOT NULL, street character varying(150) NOT NULL, barangay character varying(80) NOT NULL, city character varying(60) NOT NULL, province character varying(60) NOT NULL, country character varying(60) NOT NULL, latitude numeric(9,6), longitude numeric(9,6), is_accredited boolean NOT NULL, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_payment_method_ref (payment_method citext NOT NULL);
CREATE TABLE public.usr_payment_status_ref (payment_status citext NOT NULL);
CREATE TABLE public.usr_payments (payment_id uuid NOT NULL, payment_status citext NOT NULL, booking_id uuid NOT NULL, resident_id uuid NOT NULL, amount numeric(12,2) NOT NULL, reference_number text, paid_at timestamp with time zone, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL, payment_method citext NOT NULL);
CREATE TABLE public.usr_resident_addresses (resident_address_id uuid NOT NULL, resident_id uuid NOT NULL, condo_building_id uuid NOT NULL, tower character varying(40) NOT NULL, floor character varying(10) NOT NULL, unit_number character varying(20) NOT NULL, notes character varying(200) NOT NULL, is_default boolean NOT NULL, is_archived boolean NOT NULL, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL);
CREATE TABLE public.usr_residents (resident_id uuid NOT NULL, email character varying(254) NOT NULL, mobile_number character varying(20) NOT NULL, password_hash character varying(255) NOT NULL, full_name character varying(100) NOT NULL, created_at timestamp with time zone NOT NULL, updated_at timestamp with time zone NOT NULL, username text NOT NULL, is_verified_email boolean NOT NULL, is_verified_number boolean NOT NULL);
CREATE TABLE public.var_conname (conname name);
CREATE OR REPLACE FUNCTION public.adm_create_payroll(param_start_date date, param_end_date date, param_auto_assign boolean DEFAULT true, param_tz text DEFAULT 'Asia/Manila'::text)
 RETURNS adm_payrolls
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  var_who UUID := (SELECT auth.uid());
  var_payroll public.adm_payrolls;
  var_start_date TIMESTAMPTZ;
  var_end_date TIMESTAMPTZ;
BEGIN
  IF var_who IS NULL THEN
    RAISE EXCEPTION 'adm_create_payroll: auth required to perform action'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF NOT public.has_adm_role(ARRAY['disbursement', 'platform']) THEN
    RAISE EXCEPTION 'adm_create_payroll: role must be "disbursement" or "platform"'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  IF param_start_date IS NULL OR param_end_date IS NULL THEN
    RAISE EXCEPTION 'adm_create_payroll: start date or end date unspecified'
      USING ERRCODE = 'invalid_parameter_value';
  END IF;
  IF param_start_date > param_end_date THEN
    RAISE EXCEPTION 'adm_create_payroll: start date must be no later than the end date'
      USING ERRCODE = 'check_violation';
  END IF;
  BEGIN
    INSERT INTO public.adm_payrolls (
      payroll_status,
      start_date,
      end_date,
      aides_paid_count,
      total_payment
    ) VALUES (
      'draft',
      param_start_date,
      param_end_date,
      0,
      0.00
    ) RETURNING * INTO var_payroll;
  EXCEPTION
    WHEN exclusion_violation THEN
      RAISE EXCEPTION 'adm_create_payroll(from % to %): date range overlaps with an existing active payroll',
        param_start_date,
        param_end_date
        USING ERRCODE = 'exclusion_violation';  
  END;
  IF COALESCE(param_auto_assign, TRUE) THEN
    var_start_date := (param_start_date::TIMESTAMP AT TIME ZONE param_tz);
    var_end_date := ((param_end_date + 1)::TIMESTAMP AT TIME ZONE param_tz);
    
    PERFORM set_config('app.defer_payroll_recalculation', 'on', TRUE);
    UPDATE public.adm_disbursements d
    SET payroll_id = var_payroll.payroll_id
    WHERE d.payroll_id IS NULL
      AND d.processed_date IS NULL
      AND d.deletion_date IS NULL
      AND d.creation_date >= var_start_date
      AND d.creation_date < var_end_date
      AND NOT EXISTS (
        SELECT 1 FROM public.adm_tickets t
        WHERE t.booking_id = d.booking_id
          AND t.deletion_date IS NULL
          AND t.ticket_status IN ('open', 'review')
      );
    PERFORM set_config('app.defer_payroll_recalculation', 'off', TRUE);

    PERFORM public.adm_recalculate_payroll(var_payroll.payroll_id);
    SELECT * INTO var_payroll FROM public.adm_payrolls
    WHERE payroll_id = var_payroll.payroll_id;
  END IF;
  RETURN var_payroll;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_disbursements_ensure_booking(param_booking_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  var_aide_id UUID;
  var_status TEXT;
  var_agreed_price NUMERIC(12, 2);
  var_paid_amount NUMERIC(12, 2);
  var_paid_at TIMESTAMPTZ;
  var_disbursement_date TIMESTAMPTZ;
  var_disbursement_local_date DATE;
  var_gross NUMERIC(12, 2);
  var_payroll_id UUID := NULL;
BEGIN
  IF param_booking_id IS NULL THEN RETURN; END IF;

  SELECT aide_id, status::TEXT, COALESCE(agreed_price, base_price)
  INTO var_aide_id, var_status, var_agreed_price
  FROM public.usr_bookings
  WHERE booking_id = param_booking_id
  FOR UPDATE;
  IF NOT FOUND OR var_aide_id IS NULL OR LOWER(var_status) <> 'completed'
  THEN RETURN; END IF;

  IF EXISTS (
    SELECT 1 FROM public.adm_disbursements
    WHERE booking_id = param_booking_id
      AND aide_id = var_aide_id
      AND deletion_date IS NULL
  ) THEN RETURN; END IF;

  SELECT amount, paid_at
  INTO var_paid_amount, var_paid_at
  FROM public.usr_payments
  WHERE booking_id = param_booking_id
    AND payment_method <> 'cash'
    -- ===uncomment for adm_refunds===
    AND payment_status IN ('paid'/*, 'partially_refunded'*/)
  ORDER BY paid_at, created_at
  LIMIT 1;
  IF NOT FOUND THEN RETURN; END IF;
  
  var_gross := COALESCE(var_agreed_price, var_paid_amount);
  var_disbursement_date := COALESCE(var_paid_at, CURRENT_TIMESTAMP);
  var_disbursement_local_date := (var_disbursement_date AT TIME ZONE 'Asia/Manila')::DATE;

  IF NOT EXISTS (
    SELECT 1 FROM public.adm_tickets t
    WHERE t.booking_id = param_booking_id
      AND t.deletion_date IS NULL
      AND t.ticket_status IN ('open', 'review')
  ) THEN
    SELECT p.payroll_id INTO var_payroll_id
    FROM public.adm_payrolls p
    WHERE p.deletion_date IS NULL
      AND p.payroll_status = 'draft'
      AND var_disbursement_local_date >= p.start_date
      AND var_disbursement_local_date <= p.end_date
    LIMIT 1;
  END IF;

  INSERT INTO public.adm_disbursements (
    payroll_id,
    aide_id,
    booking_id,
    aide_gross_payment,
    grand_total,
    creation_date
  ) VALUES (
    var_payroll_id,
    var_aide_id,
    param_booking_id,
    var_gross,
    0.00,
    var_disbursement_date
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_disbursements_sync_payroll_totals()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF current_setting('app.defer_payroll_recalculation', TRUE) = 'on' THEN RETURN NULL; END IF;

  IF TG_OP = 'INSERT' THEN
    IF NEW.payroll_id IS NOT NULL AND NEW.deletion_date IS NULL THEN
      PERFORM public.adm_recalculate_payroll(NEW.payroll_id);
    END IF;
    RETURN NULL;
  END IF;

  IF TG_OP = 'DELETE' THEN
    IF OLD.payroll_id IS NOT NULL AND OLD.deletion_date IS NULL THEN
      PERFORM public.adm_recalculate_payroll(OLD.payroll_id);
    END IF;
    RETURN NULL;
  END IF;
  
  IF NEW.payroll_id IS DISTINCT FROM OLD.payroll_id
    OR NEW.aide_id IS DISTINCT FROM OLD.aide_id
    OR NEW.grand_total IS DISTINCT FROM OLD.grand_total
    OR NEW.deletion_date IS DISTINCT FROM OLD.deletion_date
  THEN
    IF OLD.payroll_id IS NOT NULL
      AND NEW.payroll_id IS NOT NULL
      AND OLD.payroll_id <> NEW.payroll_id
    THEN
      PERFORM public.adm_recalculate_payroll(LEAST(OLD.payroll_id, NEW.payroll_id));
      PERFORM public.adm_recalculate_payroll(GREATEST(OLD.payroll_id, NEW.payroll_id));
    ELSE
      IF OLD.payroll_id IS NOT NULL THEN
        PERFORM public.adm_recalculate_payroll(OLD.payroll_id);
      END IF;
      IF NEW.payroll_id IS NOT NULL
        AND NEW.payroll_id IS DISTINCT FROM OLD.payroll_id
      THEN
        PERFORM public.adm_recalculate_payroll(NEW.payroll_id);
      END IF;
    END IF;
  END IF;
  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_handle_disbursement()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  var_payroll_status CITEXT;
  var_payroll_deleted TIMESTAMPTZ;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.payroll_id IS NOT NULL THEN
    IF NEW.payroll_id IS DISTINCT FROM OLD.payroll_id
      OR NEW.aide_id IS DISTINCT FROM OLD.aide_id
      OR NEW.aide_gross_payment IS DISTINCT FROM OLD.aide_gross_payment
      OR NEW.commission_rate IS DISTINCT FROM OLD.commission_rate
      OR NEW.adjustment_fee IS DISTINCT FROM OLD.adjustment_fee
      OR NEW.grand_total IS DISTINCT FROM OLD.grand_total
      OR NEW.deletion_date IS DISTINCT FROM OLD.deletion_date
    THEN
      SELECT payroll_status, deletion_date
      INTO var_payroll_status, var_payroll_deleted
      FROM public.adm_payrolls
      WHERE payroll_id = OLD.payroll_id;
      IF var_payroll_status = 'processed' THEN
        RAISE EXCEPTION 'adm_handle_disbursement: cannot modify disbursements that are under existing processed payrolls'
          USING ERRCODE = 'check_violation';
      END IF;
    END IF;
  END IF;
  IF NEW.payroll_id IS NOT NULL AND NEW.deletion_date IS NULL THEN
    IF TG_OP = 'INSERT'
      OR NEW.payroll_id IS DISTINCT FROM OLD.payroll_id
      OR NEW.aide_id IS DISTINCT FROM OLD.aide_id
      OR NEW.aide_gross_payment IS DISTINCT FROM OLD.aide_gross_payment
      OR NEW.commission_rate IS DISTINCT FROM OLD.commission_rate
      OR NEW.adjustment_fee IS DISTINCT FROM OLD.adjustment_fee
    THEN
      SELECT payroll_status, deletion_date
      INTO var_payroll_status, var_payroll_deleted
      FROM public.adm_payrolls
      WHERE payroll_id = NEW.payroll_id;
      IF NOT FOUND OR var_payroll_deleted IS NOT NULL THEN
        RAISE EXCEPTION 'adm_handle_disbursement: payroll does not exist'
          USING ERRCODE = 'foreign_key_violation';
      END IF;
    END IF;
  END IF;
  NEW.aide_gross_payment := ROUND(NEW.aide_gross_payment, 2);
  NEW.adjustment_fee := ROUND(NEW.adjustment_fee, 2);
  NEW.grand_total := NEW.aide_gross_payment
    - ROUND(NEW.aide_gross_payment * NEW.commission_rate, 2)
    + NEW.adjustment_fee;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_handle_soft_delete()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.deletion_date IS NOT NULL OR NEW.deleted_by IS NOT NULL THEN
      RAISE EXCEPTION 'Attempt to insert soft-deleted entry into %.',
        TG_TABLE_NAME
        USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
  END IF;
  IF OLD.deletion_date IS NOT NULL THEN
    RAISE EXCEPTION 'Attempt to modify soft-deleted entry in %.',
      TG_TABLE_NAME
      USING ERRCODE = 'check_violation';
  END IF;
  IF NEW.deletion_date IS DISTINCT FROM OLD.deletion_date
    OR NEW.deleted_by IS DISTINCT FROM OLD.deleted_by
  THEN
    IF current_setting('app.allow_soft_delete', TRUE) IS DISTINCT FROM 'on'
      AND (SELECT auth.uid()) IS NOT NULL
    THEN
      RAISE EXCEPTION 'Unpermitted attempt to change deletion_date / deleted_by column of an entry in %. To perform a soft delete, call adm_soft_delete().',
        TG_TABLE_NAME
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_payrolls_restrict_bad_edits()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.aides_paid_count := 0;
    NEW.total_payment := 0.00;
    RETURN NEW;
  END IF;
  IF NEW.aides_paid_count IS DISTINCT FROM OLD.aides_paid_count
    OR NEW.total_payment IS DISTINCT FROM OLD.total_payment
  THEN
    IF current_setting('app.allow_payroll_recalculation', TRUE) IS DISTINCT FROM 'on'
      AND (SELECT auth.uid()) IS NOT NULL
    THEN
      RAISE EXCEPTION 'adm_payrolls_restrict_bad_edits: edits involving aides_paid_count and total_payment are restricted'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;
  IF (
    NEW.start_date IS DISTINCT FROM OLD.start_date
      OR NEW.end_date IS DISTINCT FROM OLD.end_date
  ) AND OLD.payroll_status <> 'draft'
  THEN
    RAISE EXCEPTION 'adm_payrolls_restrict_bad_edits: start_date and end_date can only be changed on draft'
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_recalculate_payroll(param_payroll_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  var_aides_count INT := 0;
  var_total_payment NUMERIC(12, 2) := 0.00;
BEGIN
  IF param_payroll_id IS NULL THEN RETURN; END IF;
  
  PERFORM 1 FROM public.adm_payrolls
  WHERE payroll_id = param_payroll_id
    AND deletion_date IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;

  SELECT
    COUNT(DISTINCT aide_id)::INT,
    COALESCE(SUM(grand_total), 0.00)::NUMERIC(12, 2)
  INTO var_aides_count, var_total_payment
  FROM public.adm_disbursements
  WHERE payroll_id = param_payroll_id
    AND deletion_date IS NULL;
  
  PERFORM set_config('app.allow_payroll_recalculation', 'on', TRUE);
  UPDATE public.adm_payrolls
  SET
    aides_paid_count = var_aides_count,
    total_payment = var_total_payment
  WHERE payroll_id = param_payroll_id
    AND deletion_date IS NULL;
  PERFORM set_config('app.allow_payroll_recalculation', 'off', TRUE);
END;
$function$
;
CREATE OR REPLACE FUNCTION public.adm_soft_delete(param_table_name text, param_entry_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  var_who UUID := (SELECT auth.uid());
  var_rows_affected INT := 0;
BEGIN
  IF var_who IS NULL THEN
    RAISE EXCEPTION 'adm_soft_delete: auth required to perform action'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  PERFORM set_config('app.allow_soft_delete', 'on', TRUE);
  CASE param_table_name
    WHEN 'adm_employees' THEN
      IF NOT public.has_adm_role(ARRAY['platform']) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_employees): role must be "platform"'
          USING ERRCODE = 'insufficient_privilege';
      END IF;
      IF param_entry_id = var_who THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_employees): cannot soft-delete self'
          USING ERRCODE = 'check_violation';
      END IF;
      UPDATE public.adm_employees
      SET
        deletion_date = CURRENT_TIMESTAMP,
        deleted_by = var_who,
        is_active = FALSE,
        inactive_date = COALESCE(inactive_date, CURRENT_TIMESTAMP)
      WHERE employee_id = param_entry_id
        AND deletion_date IS NULL;
      GET DIAGNOSTICS var_rows_affected = ROW_COUNT;
    
    WHEN 'adm_tickets' THEN
      IF NOT public.has_adm_role(ARRAY['support', 'platform']) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_tickets): role must be "support" or "platform"'
          USING ERRCODE = 'insufficient_privilege';
      END IF;
      UPDATE public.adm_tickets
      SET deletion_date = CURRENT_TIMESTAMP, deleted_by = var_who
      WHERE ticket_id = param_entry_id AND deletion_date IS NULL;
      GET DIAGNOSTICS var_rows_affected = ROW_COUNT;
      IF var_rows_affected > 0 THEN
        UPDATE public.adm_ticket_notes
        SET deletion_date = CURRENT_TIMESTAMP, deleted_by = var_who
        WHERE ticket_id = param_entry_id
          AND deletion_date IS NULL;
      END IF;
    
    WHEN 'adm_ticket_notes' THEN
      IF NOT public.has_adm_role(ARRAY['support', 'platform']) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_ticket_notes): role must be "support" or "platform"'
          USING ERRCODE = 'insufficient_privilege';
      END IF;
      UPDATE public.adm_ticket_notes
      SET deletion_date = CURRENT_TIMESTAMP, deleted_by = var_who
      WHERE note_id = param_entry_id
        AND deletion_date IS NULL
        AND (public.has_adm_role(ARRAY['platform']) OR employee_id = var_who);
      GET DIAGNOSTICS var_rows_affected = ROW_COUNT;
    
    WHEN 'adm_payrolls' THEN
      IF NOT public.has_adm_role(ARRAY['disbursement', 'platform']) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_payrolls): role must be "disbursement" or "platform"'
          USING ERRCODE = 'insufficient_privilege';
      END IF;
      IF EXISTS (
        SELECT 1 FROM public.adm_disbursements
        WHERE payroll_id = param_entry_id
          AND deletion_date IS NULL
      ) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_payrolls): target entry is still an ongoing disbursement'
          USING ERRCODE = 'foreign_key_violation';
      END IF;
      UPDATE public.adm_payrolls
      SET deletion_date = CURRENT_TIMESTAMP, deleted_by = var_who
      WHERE payroll_id = param_entry_id
        AND deletion_date IS NULL
        AND payroll_status <> 'processed';
      GET DIAGNOSTICS var_rows_affected = ROW_COUNT;
    
    WHEN 'adm_disbursements' THEN
      IF NOT public.has_adm_role(ARRAY['disbursement', 'platform']) THEN
        RAISE EXCEPTION 'adm_soft_delete(adm_payrolls): role must be "disbursement" or "platform"'
          USING ERRCODE = 'insufficient_privilege';
      END IF;
      UPDATE public.adm_disbursements
      SET deletion_date = CURRENT_TIMESTAMP,
        deleted_by = var_who
      WHERE disbursement_id = param_entry_id
        AND deletion_date IS NULL
        AND processed_date IS NULL;
      GET DIAGNOSTICS var_rows_affected = ROW_COUNT;
    
    ELSE
      RAISE EXCEPTION 'adm_soft_delete(%): soft deletion unsupported',
        param_table_name
        USING ERRCODE = 'invalid_parameter_value';
  END CASE;
  IF var_rows_affected = 0 THEN
    RAISE EXCEPTION 'adm_soft_delete(%): entry not found or unmarkable for soft deletion',
      param_table_name
      USING ERRCODE = 'no_data_found';
  END IF;
  RETURN TRUE;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.assign_daily_code()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Manila')::DATE;
  v_seq INT;
  v_code TEXT;
BEGIN
  INSERT INTO public.daily_code_counters (prefix, code_date, last_val)
  VALUES (TG_ARGV[0], v_today, 1000)
  ON CONFLICT (prefix, code_date)
  DO UPDATE SET last_val = public.daily_code_counters.last_val + 1
  RETURNING last_val INTO v_seq;

  CASE TG_TABLE_NAME
    WHEN 'adm_tickets' THEN
      IF NEW.ticket_code IS NOT NULL THEN RETURN NEW; END IF;
    WHEN 'usr_bookings' THEN
      IF NEW.booking_code IS NOT NULL THEN RETURN NEW; END IF;
    WHEN 'adm_disbursements' THEN
      IF NEW.disbursement_code IS NOT NULL THEN RETURN NEW; END IF;
    WHEN 'adm_payrolls' THEN
      IF NEW.payroll_code IS NOT NULL THEN RETURN NEW; END IF;
    WHEN 'adm_refunds' THEN
      IF NEW.refund_code IS NOT NULL THEN RETURN NEW; END IF;
    ELSE
      RETURN NEW;
  END CASE;
  
  v_code := TG_ARGV[0] || '-' || v_seq::TEXT || '-' || to_char(v_today, 'YYYYMMDD');

  /*
  IF TG_TABLE_NAME = 'adm_tickets' AND NEW.ticket_code IS NULL THEN
    NEW.ticket_code := v_code;
  ELSIF TG_TABLE_NAME = 'usr_bookings' AND NEW.booking_code IS NULL THEN
    NEW.booking_code := v_code;
  ELSIF TG_TABLE_NAME = 'adm_disbursements' AND NEW.disbursement_code IS NULL THEN
    NEW.disbursement_code := v_code;
  ELSIF TG_TABLE_NAME = 'adm_payrolls' AND NEW.payroll_code IS NULL THEN
    NEW.payroll_code := v_code;
  ELSIF TG_TABLE_NAME = 'adm_refunds' AND NEW.refund_code IS NULL THEN
    NEW.refund_code := v_code;
  END IF;
  */

  CASE TG_TABLE_NAME
    WHEN 'adm_tickets' THEN
      NEW.ticket_code := v_code;
    WHEN 'usr_bookings' THEN
      NEW.booking_code := v_code;
    WHEN 'adm_disbursements' THEN
      NEW.disbursement_code := v_code;
    WHEN 'adm_payrolls' THEN
      NEW.payroll_code := v_code;
    WHEN 'adm_refunds' THEN
      NEW.refund_code := v_code;
  END CASE;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.check_aide_contact_exists(p_phone text DEFAULT NULL::text, p_email text DEFAULT NULL::text)
 RETURNS TABLE(phone_exists boolean, email_exists boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_phone_suffix text;
  v_email text;
begin
  -- Normalize to last 10 digits (e.g., 9170000008 from +639170000008 / 639170000008 / 09170000008)
  v_phone_suffix := right(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), 10);
  v_email := lower(trim(coalesce(p_email, '')));

  return query
  select
    case
      when length(v_phone_suffix) = 10 then exists (
        select 1
        from public.aide_aides a
        where right(regexp_replace(coalesce(a.phone_number, ''), '\D', '', 'g'), 10) = v_phone_suffix
      )
      else false
    end as phone_exists,
    case
      when v_email <> '' then exists (
        select 1
        from public.aide_aides a
        where lower(trim(coalesce(a.email, ''))) = v_email
      )
      else false
    end as email_exists;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.delete_test_aide(p_email text, p_phone text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  n integer;
BEGIN
  -- Only ever touch known test accounts.
  IF p_email IS NULL
     OR NOT (p_email = 'test-aide@example.com' OR p_email LIKE 'e2e.%@example.com') THEN
    RAISE EXCEPTION 'not a test account: %', p_email;
  END IF;

  DELETE FROM public.aide_aides
  WHERE email = p_email
     OR (
       p_phone IS NOT NULL
       AND phone_number IN (p_phone, '+' || p_phone)
       AND (email IS NULL OR email = 'test-aide@example.com' OR email LIKE 'e2e.%@example.com')
     );
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.delete_test_auth_user(p_email text, p_phone text DEFAULT NULL::text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  n integer;
BEGIN
  IF p_email IS NULL
     OR NOT (p_email = 'test-aide@example.com' OR p_email LIKE 'e2e.%@example.com') THEN
    RAISE EXCEPTION 'not a test account: %', p_email;
  END IF;

  -- 1. aide row first (it may reference auth.users)
  DELETE FROM public.aide_aides
  WHERE email = p_email
     OR (
       p_phone IS NOT NULL
       AND phone_number IN (p_phone, '+' || p_phone)
       AND (email IS NULL OR email = 'test-aide@example.com' OR email LIKE 'e2e.%@example.com')
     );

  -- 2. then the auth user
  DELETE FROM auth.users
  WHERE email = p_email
     OR (
       p_phone IS NOT NULL
       AND phone IN (p_phone, '+' || p_phone)
       AND (email IS NULL OR email = 'test-aide@example.com' OR email LIKE 'e2e.%@example.com')
     );
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_employee_login_email(username text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  RETURN employee_email::TEXT
  FROM public.adm_employees
  WHERE employee_username = username
    AND is_active
    AND deletion_date IS NULL
  LIMIT 1;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.has_adm_role(roles text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.adm_employees
	WHERE employee_id = (SELECT auth.uid())
	  AND is_active
    AND deletion_date IS NULL
    AND LOWER(employee_role::TEXT) = ANY(roles)
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.hook_block_oauth_signup(event jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
AS $function$
declare
  provider text;
begin
  provider := coalesce(event->'user'->'app_metadata'->>'provider', '');

  -- Block brand-new account creation from Google/Facebook OAuth
  -- Existing aides who already have a confirmed email on their phone account
  -- bypass this hook via Supabase automatic identity linking.
  if provider in ('google', 'facebook') then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', 'No aide account found for this email. Please sign up with your phone number first.'
      )
    );
  end if;

  return '{}'::jsonb;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
  tbl name;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        SELECT c.relname INTO tbl FROM pg_catalog.pg_class c WHERE c.oid = cmd.objid;
        EXECUTE format('alter table if exists %I.%I enable row level security', cmd.schema_name, tbl);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.sync_aide_service_category_names()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  SELECT first_name INTO NEW.aide_name
  FROM public.aide_aides
  WHERE id = NEW.aide_id;

  SELECT name INTO NEW.service_type
  FROM public.aide_service_categories
  WHERE service_category_id = NEW.service_category_id;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.usr_bookings_auto_disbursement()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF LOWER(NEW.status::TEXT) = 'completed'
    AND NEW.aide_id IS NOT NULL
    AND (
      LOWER(OLD.status::TEXT) IS DISTINCT FROM 'completed'
        OR OLD.aide_id IS DISTINCT FROM NEW.aide_id
    ) THEN PERFORM public.adm_disbursements_ensure_booking(NEW.booking_id);
    END IF;
    RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.usr_log_booking_status()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  INSERT INTO usr_booking_status_history (booking_id, from_status, to_status, changed_by_role, changed_by_id)
  VALUES (
    NEW.booking_id,
    CASE WHEN TG_OP = 'UPDATE' THEN OLD.status END,
    NEW.status,
    coalesce(nullif(current_setting('app.actor_role', true), ''), 'system'),
    nullif(current_setting('app.actor_id', true), '')::uuid
  );
  RETURN NULL;
END $function$
;
CREATE OR REPLACE FUNCTION public.usr_payments_auto_disbursement()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF NEW.payment_status = 'paid'
    AND NEW.payment_status <> 'cash'
    AND (TG_OP = 'INSERT' OR OLD.payment_status IS DISTINCT FROM 'paid')
  THEN PERFORM public.adm_disbursements_ensure_booking(NEW.booking_id);
  END IF;
  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.usr_payments_handle_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  NEW.amount := ROUND(NEW.amount, 2);
  IF TG_OP = 'INSERT' THEN
    /* ===uncomment for adm_refunds===
    IF NEW.payment_status IN ('partially_refunded', 'refunded') THEN
      RAISE EXCEPTION 'usr_payments_handle_change: cannot directly insert refunded payments'
        USING ERRCODE = 'check_violation';
    END IF;
    */
    IF NEW.payment_status = 'paid' THEN
      NEW.paid_at := COALESCE(NEW.paid_at, CURRENT_TIMESTAMP);
    ELSE
      NEW.paid_at := NULL;
    END IF;
    RETURN NEW;
  END IF;

  NEW.updated_at := CURRENT_TIMESTAMP;
  IF NEW.booking_id IS DISTINCT FROM OLD.booking_id
    OR NEW.resident_id IS DISTINCT FROM OLD.resident_id
  THEN
    RAISE EXCEPTION 'usr_payments_handle_change: booking_id and resident_id cannot be altered'
      USING ERRCODE = 'check_violation';
  END IF;
  -- ===uncomment for adm_refunds===
  IF OLD.payment_status IN ('paid'/*, 'partially_refunded', 'refunded'*/) THEN
    IF NEW.amount IS DISTINCT FROM OLD.amount
      OR NEW.payment_method IS DISTINCT FROM OLD.payment_method
    THEN
      RAISE EXCEPTION 'usr_payments_handle_change: cannot modify amount or method as payment has already been settled'
        USING ERRCODE = 'check_violation';
    END IF;
  END IF;
  IF NEW.payment_status IS DISTINCT FROM OLD.payment_status THEN
    /* ===uncomment for adm_refunds===
    IF NEW.payment_status IN ('partially_refunded', 'refunded')
      AND current_setting('app.allow_payment_refund_sync', TRUE) IS DISTINCT FROM 'on'
    THEN
      RAISE EXCEPTION 'usr_payments_handle_change: payment_status can only be changed by trigger'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
    */
    -- ===uncomment for adm_refunds===
    IF OLD.payment_status IN ('paid'/*, 'partially_refunded', 'refunded'*/)
      AND NEW.payment_status IN ('pending', 'failed')
    THEN
      RAISE EXCEPTION 'usr_payments_handle_change: cannot revert settled payment back to %', NEW.payment_status
        USING ERRCODE = 'check_violation';
    END IF;
    IF NEW.payment_status = 'paid' THEN
      NEW.paid_at := COALESCE(NEW.paid_at, CURRENT_TIMESTAMP);
    END IF;
  END IF;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.usr_touch_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END $function$
;
ALTER TABLE public.adm_disbursements ALTER COLUMN adjustment_fee SET DEFAULT 0.0;
ALTER TABLE public.adm_disbursements ALTER COLUMN commission_rate SET DEFAULT 0.15;
ALTER TABLE public.adm_disbursements ALTER COLUMN creation_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_disbursements ALTER COLUMN disbursement_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.adm_employees ALTER COLUMN creation_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_employees ALTER COLUMN is_active SET DEFAULT true;
ALTER TABLE public.adm_payrolls ALTER COLUMN aides_paid_count SET DEFAULT 0;
ALTER TABLE public.adm_payrolls ALTER COLUMN creation_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_payrolls ALTER COLUMN payroll_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.adm_payrolls ALTER COLUMN payroll_status SET DEFAULT 'pending'::citext;
ALTER TABLE public.adm_payrolls ALTER COLUMN total_payment SET DEFAULT 0.00;
ALTER TABLE public.adm_refunds ALTER COLUMN creation_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_refunds ALTER COLUMN refund_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.adm_refunds ALTER COLUMN refund_reason SET DEFAULT ''::text;
ALTER TABLE public.adm_refunds ALTER COLUMN refund_status SET DEFAULT 'pending'::citext;
ALTER TABLE public.adm_ticket_notes ALTER COLUMN creation_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_ticket_notes ALTER COLUMN note SET DEFAULT ''::text;
ALTER TABLE public.adm_ticket_notes ALTER COLUMN note_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.adm_tickets ALTER COLUMN receive_date SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.adm_tickets ALTER COLUMN ticket_description SET DEFAULT ''::text;
ALTER TABLE public.adm_tickets ALTER COLUMN ticket_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_aides_category ALTER COLUMN aide_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_aides_category ALTER COLUMN category_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_aides_service_categories ALTER COLUMN aide_id SET DEFAULT auth.uid();
ALTER TABLE public.aide_aides_service_categories ALTER COLUMN service_category_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_aides ALTER COLUMN creation_date SET DEFAULT now();
ALTER TABLE public.aide_aides ALTER COLUMN first_name SET DEFAULT ''::text;
ALTER TABLE public.aide_aides ALTER COLUMN id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_aides ALTER COLUMN is_active SET DEFAULT false;
ALTER TABLE public.aide_aides ALTER COLUMN is_deleted SET DEFAULT false;
ALTER TABLE public.aide_aides ALTER COLUMN jobs_count SET DEFAULT 0;
ALTER TABLE public.aide_aides ALTER COLUMN last_name SET DEFAULT ''::text;
ALTER TABLE public.aide_aides ALTER COLUMN phone_number SET DEFAULT ''::text;
ALTER TABLE public.aide_aides ALTER COLUMN rating SET DEFAULT 0.0;
ALTER TABLE public.aide_booking_attachments ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.aide_booking_attachments ALTER COLUMN photo_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_condo_distances ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.aide_condominium_accreditations ALTER COLUMN accreditation_status SET DEFAULT '''Pending'''::text;
ALTER TABLE public.aide_condominium_accreditations ALTER COLUMN aide_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_condominium_accreditations ALTER COLUMN condo_building_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_locations ALTER COLUMN last_location_ping SET DEFAULT now();
ALTER TABLE public.aide_locations ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.aide_service_categories ALTER COLUMN description SET DEFAULT ''::text;
ALTER TABLE public.aide_service_categories ALTER COLUMN is_active SET DEFAULT true;
ALTER TABLE public.aide_service_categories ALTER COLUMN service_category_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.aide_service_categories ALTER COLUMN sort_order SET DEFAULT 0;
ALTER TABLE public.daily_code_counters ALTER COLUMN last_val SET DEFAULT 1000;
ALTER TABLE public.usr_booking_charges ALTER COLUMN booking_charge_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_booking_charges ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_booking_charges ALTER COLUMN status SET DEFAULT 'approved'::text;
ALTER TABLE public.usr_booking_charges ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.usr_booking_messages ALTER COLUMN booking_message_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_booking_messages ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_booking_messages ALTER COLUMN message_type SET DEFAULT 'TEXT'::text;
ALTER TABLE public.usr_booking_offers ALTER COLUMN booking_offer_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_booking_offers ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_booking_offers ALTER COLUMN status SET DEFAULT 'open'::character varying;
ALTER TABLE public.usr_booking_offers ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.usr_booking_reviews ALTER COLUMN review SET DEFAULT ''::text;
ALTER TABLE public.usr_booking_reviews ALTER COLUMN reviewed_at SET DEFAULT now();
ALTER TABLE public.usr_booking_status_history ALTER COLUMN booking_status_history_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_booking_status_history ALTER COLUMN changed_at SET DEFAULT clock_timestamp();
ALTER TABLE public.usr_bookings ALTER COLUMN booking_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_bookings ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_bookings ALTER COLUMN description SET DEFAULT ''::character varying;
ALTER TABLE public.usr_bookings ALTER COLUMN symptoms SET DEFAULT '{}'::text[];
ALTER TABLE public.usr_bookings ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.usr_condominiums ALTER COLUMN barangay SET DEFAULT ''::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN city SET DEFAULT ''::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN condo_building_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_condominiums ALTER COLUMN country SET DEFAULT 'Philippines'::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_condominiums ALTER COLUMN is_accredited SET DEFAULT false;
ALTER TABLE public.usr_condominiums ALTER COLUMN province SET DEFAULT ''::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN street SET DEFAULT ''::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN street_number SET DEFAULT ''::character varying;
ALTER TABLE public.usr_condominiums ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.usr_payments ALTER COLUMN created_at SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.usr_payments ALTER COLUMN payment_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_payments ALTER COLUMN payment_status SET DEFAULT 'pending'::citext;
ALTER TABLE public.usr_payments ALTER COLUMN updated_at SET DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_resident_addresses ALTER COLUMN floor SET DEFAULT ''::character varying;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN is_archived SET DEFAULT false;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN is_default SET DEFAULT false;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN notes SET DEFAULT ''::character varying;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN resident_address_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_resident_addresses ALTER COLUMN tower SET DEFAULT ''::character varying;
ALTER TABLE public.usr_resident_addresses ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.usr_residents ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.usr_residents ALTER COLUMN is_verified_email SET DEFAULT false;
ALTER TABLE public.usr_residents ALTER COLUMN is_verified_number SET DEFAULT false;
ALTER TABLE public.usr_residents ALTER COLUMN resident_id SET DEFAULT gen_random_uuid();
ALTER TABLE public.usr_residents ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_pkey PRIMARY KEY (disbursement_id);
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_check1 CHECK (((aide_gross_payment >= 0.0) AND (grand_total >= 0.0)));
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_check2 CHECK (((processed_date IS NULL) OR (processed_date >= creation_date)));
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_commission_rate_check CHECK (((commission_rate >= 0.0) AND (commission_rate <= 1.0)));
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_disbursement_code_key UNIQUE (disbursement_code);
ALTER TABLE public.adm_disbursements ADD CONSTRAINT chk_adm_disbursements_deletion_after_creation CHECK (((deletion_date IS NULL) OR (deletion_date >= creation_date)));
ALTER TABLE public.adm_disbursements ADD CONSTRAINT chk_adm_disbursements_grand_total CHECK ((grand_total = ((aide_gross_payment - round((aide_gross_payment * commission_rate), 2)) + adjustment_fee)));
ALTER TABLE public.adm_disbursements ADD CONSTRAINT chk_adm_disbursements_soft_delete CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.adm_employee_role_ref ADD CONSTRAINT adm_employee_role_ref_pkey PRIMARY KEY (employee_role);
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_pkey PRIMARY KEY (employee_id);
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_employee_email_key UNIQUE (employee_email);
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_employee_username_key UNIQUE (employee_username);
ALTER TABLE public.adm_employees ADD CONSTRAINT chk_adm_employees_deletion_after_creation CHECK (((deletion_date IS NULL) OR (deletion_date >= creation_date)));
ALTER TABLE public.adm_employees ADD CONSTRAINT chk_adm_employees_soft_delete CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.adm_payroll_status_ref ADD CONSTRAINT adm_payroll_status_ref_pkey PRIMARY KEY (payroll_status);
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_pkey PRIMARY KEY (payroll_id);
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payroll_no_date_overlapping EXCLUDE USING gist (daterange(start_date, end_date, '[]'::text) WITH &&) WHERE ((deletion_date IS NULL));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_aides_paid_count_check CHECK ((aides_paid_count >= 0));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_check CHECK ((start_date <= end_date));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_check1 CHECK (((approval_date IS NULL) OR (approval_date >= creation_date)));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_payroll_code_key UNIQUE (payroll_code);
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_total_payment_check CHECK ((total_payment >= 0.0));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT chk_adm_payrolls_deletion_after_creation CHECK (((deletion_date IS NULL) OR (deletion_date >= creation_date)));
ALTER TABLE public.adm_payrolls ADD CONSTRAINT chk_adm_payrolls_soft_delete CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.adm_refund_status_ref ADD CONSTRAINT adm_refund_status_ref_pkey PRIMARY KEY (refund_status);
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_pkey PRIMARY KEY (refund_id);
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check CHECK (((refund_status <> ALL (ARRAY['approved'::citext, 'processed'::citext])) OR ((approved_by IS NOT NULL) AND (approval_date IS NOT NULL))));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check1 CHECK (((refund_status <> 'processed'::citext) OR ((processed_by IS NOT NULL) AND (processed_date IS NOT NULL) AND (refund_reference_number IS NOT NULL) AND (btrim(refund_reference_number) <> ''::text))));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check2 CHECK (((approved_by IS NULL) OR (approval_date IS NOT NULL)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check3 CHECK (((processed_by IS NULL) OR (processed_date IS NOT NULL)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check4 CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check5 CHECK (((approval_date IS NULL) OR (approval_date >= creation_date)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check6 CHECK (((processed_date IS NULL) OR (processed_date >= creation_date)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_check7 CHECK (((deletion_date IS NULL) OR (deletion_date >= creation_date)));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_refund_amount_check CHECK ((refund_amount > 0.0));
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_refund_code_key UNIQUE (refund_code);
ALTER TABLE public.adm_ticket_category_ref ADD CONSTRAINT adm_ticket_category_ref_pkey PRIMARY KEY (ticket_category);
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT adm_ticket_notes_pkey PRIMARY KEY (note_id);
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT chk_adm_ticket_notes_deletion_after_creation CHECK (((deletion_date IS NULL) OR (deletion_date >= creation_date)));
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT chk_adm_ticket_notes_soft_delete CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.adm_ticket_status_ref ADD CONSTRAINT adm_ticket_status_ref_pkey PRIMARY KEY (ticket_status);
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_pkey PRIMARY KEY (ticket_id);
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_check CHECK ((num_nonnulls(resident_id, aide_id) >= 1));
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_check1 CHECK (((resolve_date IS NULL) OR (resolve_date >= receive_date)));
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_ticket_code_key UNIQUE (ticket_code);
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_ticket_user_type_check CHECK ((ticket_user_type = ANY (ARRAY['resident'::text, 'aide'::text])));
ALTER TABLE public.adm_tickets ADD CONSTRAINT chk_adm_tickets_deletion_after_receive CHECK (((deletion_date IS NULL) OR (deletion_date >= receive_date)));
ALTER TABLE public.adm_tickets ADD CONSTRAINT chk_adm_tickets_soft_delete CHECK (((deleted_by IS NULL) OR (deletion_date IS NOT NULL)));
ALTER TABLE public.aide_aides ADD CONSTRAINT aides_pkey PRIMARY KEY (id);
ALTER TABLE public.aide_aides_category ADD CONSTRAINT aide_aides_category_pkey PRIMARY KEY (aide_id, category_id);
ALTER TABLE public.aide_aides_service_categories ADD CONSTRAINT aide_aides_service_categories_pkey PRIMARY KEY (aide_id, service_category_id);
ALTER TABLE public.aide_booking_attachments ADD CONSTRAINT aide_booking_attachments_attachment_type_check CHECK ((attachment_type = ANY (ARRAY['booking_photo'::text, 'part'::text, 'receipt'::text])));
ALTER TABLE public.aide_booking_attachments ADD CONSTRAINT usr_booking_completion_photos_pkey PRIMARY KEY (photo_id);
ALTER TABLE public.aide_condo_distances ADD CONSTRAINT aide_condo_distances_pkey PRIMARY KEY (aide_id, condo_building_id);
ALTER TABLE public.aide_condominium_accreditations ADD CONSTRAINT aide_condominium_accreditations_pkey PRIMARY KEY (aide_id, condo_building_id);
ALTER TABLE public.aide_locations ADD CONSTRAINT aide_locations_pkey PRIMARY KEY (aide_id);
ALTER TABLE public.aide_locations ADD CONSTRAINT aide_locations_latitude_check CHECK (((last_latitude >= (- (90)::numeric)) AND (last_latitude <= (90)::numeric)));
ALTER TABLE public.aide_locations ADD CONSTRAINT aide_locations_longitude_check CHECK (((last_longitude >= (- (180)::numeric)) AND (last_longitude <= (180)::numeric)));
ALTER TABLE public.aide_service_categories ADD CONSTRAINT aide_service_categories_pkey PRIMARY KEY (service_category_id);
ALTER TABLE public.aide_service_categories ADD CONSTRAINT aide_service_categories_name_key UNIQUE (name);
ALTER TABLE public.aide_service_prices ADD CONSTRAINT aide_service_prices_pkey PRIMARY KEY (service_category_id, service_type);
ALTER TABLE public.aide_service_prices ADD CONSTRAINT aide_service_prices_base_price_check CHECK ((base_price >= (0)::numeric));
ALTER TABLE public.aide_service_prices ADD CONSTRAINT aide_service_prices_service_type_check CHECK ((service_type = ANY (ARRAY['CHECKUP'::text, 'STANDARD'::text, 'MAJOR'::text])));
ALTER TABLE public.daily_code_counters ADD CONSTRAINT daily_code_counters_pkey PRIMARY KEY (prefix, code_date);
ALTER TABLE public.usr_booking_charges ADD CONSTRAINT booking_charges_pkey PRIMARY KEY (booking_charge_id);
ALTER TABLE public.usr_booking_charges ADD CONSTRAINT usr_booking_charges_amount_check CHECK ((amount > (0)::numeric));
ALTER TABLE public.usr_booking_charges ADD CONSTRAINT usr_booking_charges_label_check CHECK ((length((label)::text) > 0));
ALTER TABLE public.usr_booking_charges ADD CONSTRAINT usr_booking_charges_status_check CHECK ((status = ANY (ARRAY['approved'::text, 'void'::text])));
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT booking_messages_pkey PRIMARY KEY (booking_message_id);
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT usr_booking_messages_attachment_check CHECK ((((message_type = 'TEXT'::text) AND (attachment_url IS NULL) AND (body IS NOT NULL) AND (length(TRIM(BOTH FROM body)) > 0)) OR ((message_type = 'IMAGE'::text) AND (body IS NULL) AND (attachment_url IS NOT NULL) AND (length(TRIM(BOTH FROM attachment_url)) > 0))));
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT usr_booking_messages_body_check CHECK ((length((body)::text) > 0));
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT usr_booking_messages_message_type_check CHECK ((message_type = ANY (ARRAY['TEXT'::text, 'IMAGE'::text])));
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT usr_booking_messages_sender_check CHECK ((sender = ANY (ARRAY['resident'::text, 'aide'::text])));
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT booking_offers_pkey PRIMARY KEY (booking_offer_id);
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT booking_offers_booking_id_aide_id_key UNIQUE (booking_id, aide_id);
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT usr_booking_offers_kind_check CHECK ((kind = ANY (ARRAY['accept'::text, 'counter'::text])));
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT usr_booking_offers_price_check CHECK ((price >= (0)::numeric));
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT usr_booking_offers_status_check CHECK ((status = ANY (ARRAY['open'::text, 'accepted'::text, 'declined'::text, 'withdrawn'::text, 'expired'::text])));
ALTER TABLE public.usr_booking_reviews ADD CONSTRAINT usr_booking_reviews_pkey PRIMARY KEY (booking_id);
ALTER TABLE public.usr_booking_reviews ADD CONSTRAINT usr_booking_reviews_rating_check CHECK (((rating >= 1) AND (rating <= 5)));
ALTER TABLE public.usr_booking_status_history ADD CONSTRAINT usr_booking_status_history_pkey PRIMARY KEY (booking_status_history_id);
ALTER TABLE public.usr_booking_status_history ADD CONSTRAINT usr_booking_status_history_changed_by_role_check CHECK ((changed_by_role = ANY (ARRAY['resident'::text, 'aide'::text, 'admin'::text, 'system'::text])));
ALTER TABLE public.usr_bookings ADD CONSTRAINT bookings_pkey PRIMARY KEY (booking_id);
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_agreed_price_check CHECK (((aide_id IS NULL) = (agreed_price IS NULL)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_aide_assigned_check CHECK (((status <> ALL (ARRAY['Accepted'::text, 'Confirmed'::text, 'On the way'::text, 'Arrived'::text, 'In Progress'::text, 'Billing'::text, 'Completed'::text])) OR (aide_id IS NOT NULL)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_aide_open_check CHECK (((status <> ALL (ARRAY['Requested'::text, 'Pending Confirmation'::text])) OR (aide_id IS NULL)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_booking_code_key UNIQUE (booking_code);
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_booking_type_check CHECK ((booking_type = ANY (ARRAY['on-demand'::text, 'scheduled'::text])));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_cancel_reason_check CHECK (((cancel_reason IS NULL) OR (status = 'Cancelled'::text)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_eta_check CHECK (((eta_minutes >= 0) AND (eta_minutes <= 600)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_payment_method_check CHECK ((payment_method = ANY (ARRAY['gcash'::text, 'cash'::text])));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_report_len_check CHECK (((report IS NULL) OR (length(report) <= 500)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_report_required_check CHECK (((status <> ALL (ARRAY['Billing'::text, 'Completed'::text])) OR (length(btrim(COALESCE(report, ''::text))) > 0)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_prices_check CHECK (((price_offer >= (0)::numeric) AND (base_price >= (0)::numeric) AND (agreed_price >= (0)::numeric)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_scheduled_check CHECK (((booking_type = 'scheduled'::text) = (scheduled_for IS NOT NULL)));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_service_type_check CHECK ((service_type = ANY (ARRAY['CHECKUP'::text, 'STANDARD'::text, 'MAJOR'::text])));
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_status_check CHECK ((status = ANY (ARRAY['Requested'::text, 'Pending Confirmation'::text, 'Accepted'::text, 'Confirmed'::text, 'On the way'::text, 'Arrived'::text, 'In Progress'::text, 'Billing'::text, 'Completed'::text, 'Declined'::text, 'Cancelled'::text])));
ALTER TABLE public.usr_condominiums ADD CONSTRAINT usr_condominiums_pkey PRIMARY KEY (condo_building_id);
ALTER TABLE public.usr_condominiums ADD CONSTRAINT usr_condominiums_latitude_check CHECK (((latitude >= ('-90'::integer)::numeric) AND (latitude <= (90)::numeric)));
ALTER TABLE public.usr_condominiums ADD CONSTRAINT usr_condominiums_longitude_check CHECK (((longitude >= ('-180'::integer)::numeric) AND (longitude <= (180)::numeric)));
ALTER TABLE public.usr_condominiums ADD CONSTRAINT usr_condominiums_name_key UNIQUE (name);
ALTER TABLE public.usr_payment_method_ref ADD CONSTRAINT usr_payment_status_ref_pkey PRIMARY KEY (payment_method);
ALTER TABLE public.usr_payment_status_ref ADD CONSTRAINT usr_payment_status_ref_pkey1 PRIMARY KEY (payment_status);
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_pkey PRIMARY KEY (payment_id);
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_amount_check CHECK ((amount > 0.0));
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_check CHECK (((payment_status <> ALL (ARRAY['paid'::citext, 'partially_refunded'::citext, 'refunded'::citext])) OR (paid_at IS NOT NULL)));
ALTER TABLE public.usr_resident_addresses ADD CONSTRAINT usr_resident_addresses_pkey PRIMARY KEY (resident_address_id);
ALTER TABLE public.usr_resident_addresses ADD CONSTRAINT usr_resident_addresses_resident_address_id_resident_id_key UNIQUE (resident_address_id, resident_id);
ALTER TABLE public.usr_residents ADD CONSTRAINT residents_pkey PRIMARY KEY (resident_id);
ALTER TABLE public.usr_residents ADD CONSTRAINT residents_email_key UNIQUE (email);
ALTER TABLE public.usr_residents ADD CONSTRAINT residents_mobile_number_key UNIQUE (mobile_number);
ALTER TABLE public.usr_residents ADD CONSTRAINT residents_username_check CHECK ((length(username) <= 50));
ALTER TABLE public.usr_residents ADD CONSTRAINT residents_username_key UNIQUE (username);
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id) ON DELETE RESTRICT;
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_disbursements ADD CONSTRAINT adm_disbursements_payroll_id_fkey FOREIGN KEY (payroll_id) REFERENCES adm_payrolls(payroll_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.adm_employees ADD CONSTRAINT adm_employees_employee_role_fkey FOREIGN KEY (employee_role) REFERENCES adm_employee_role_ref(employee_role) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_payrolls ADD CONSTRAINT adm_payrolls_payroll_status_fkey FOREIGN KEY (payroll_status) REFERENCES adm_payroll_status_ref(payroll_status) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES usr_payments(payment_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_processed_by_fkey FOREIGN KEY (processed_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_refund_status_fkey FOREIGN KEY (refund_status) REFERENCES adm_refund_status_ref(refund_status) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_resident_id_fkey FOREIGN KEY (resident_id) REFERENCES usr_residents(resident_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_refunds ADD CONSTRAINT adm_refunds_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES adm_tickets(ticket_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT adm_ticket_notes_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT adm_ticket_notes_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_ticket_notes ADD CONSTRAINT adm_ticket_notes_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES adm_tickets(ticket_id) ON DELETE CASCADE;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id) ON DELETE RESTRICT;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_assigned_employee_id_fkey FOREIGN KEY (assigned_employee_id) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_deleted_by_fkey FOREIGN KEY (deleted_by) REFERENCES adm_employees(employee_id) ON DELETE SET NULL;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_resident_id_fkey FOREIGN KEY (resident_id) REFERENCES usr_residents(resident_id) ON DELETE RESTRICT;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_ticket_category_fkey FOREIGN KEY (ticket_category) REFERENCES adm_ticket_category_ref(ticket_category) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.adm_tickets ADD CONSTRAINT adm_tickets_ticket_status_fkey FOREIGN KEY (ticket_status) REFERENCES adm_ticket_status_ref(ticket_status) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.aide_aides_category ADD CONSTRAINT aide_aides_category_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id);
ALTER TABLE public.aide_aides_category ADD CONSTRAINT aide_aides_category_category_id_fkey FOREIGN KEY (category_id) REFERENCES aide_service_categories(service_category_id);
ALTER TABLE public.aide_aides_service_categories ADD CONSTRAINT aide_aides_service_categories_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id) ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE public.aide_aides_service_categories ADD CONSTRAINT aide_aides_service_categories_service_category_id_fkey FOREIGN KEY (service_category_id) REFERENCES aide_service_categories(service_category_id) ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE public.aide_condo_distances ADD CONSTRAINT aide_condo_distances_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id) ON DELETE CASCADE;
ALTER TABLE public.aide_condo_distances ADD CONSTRAINT aide_condo_distances_condo_building_id_fkey FOREIGN KEY (condo_building_id) REFERENCES usr_condominiums(condo_building_id) ON DELETE CASCADE;
ALTER TABLE public.aide_condominium_accreditations ADD CONSTRAINT aide_condominium_accreditations_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id);
ALTER TABLE public.aide_condominium_accreditations ADD CONSTRAINT aide_condominium_accreditations_condo_building_id_fkey FOREIGN KEY (condo_building_id) REFERENCES usr_condominiums(condo_building_id);
ALTER TABLE public.aide_locations ADD CONSTRAINT aide_locations_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id) ON DELETE CASCADE;
ALTER TABLE public.aide_service_prices ADD CONSTRAINT aide_service_prices_service_category_id_fkey FOREIGN KEY (service_category_id) REFERENCES aide_service_categories(service_category_id);
ALTER TABLE public.usr_booking_charges ADD CONSTRAINT booking_charges_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_booking_messages ADD CONSTRAINT booking_messages_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_booking_offers ADD CONSTRAINT booking_offers_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_bookings ADD CONSTRAINT bookings_resident_id_fkey FOREIGN KEY (resident_id) REFERENCES usr_residents(resident_id);
ALTER TABLE public.aide_booking_attachments ADD CONSTRAINT usr_booking_completion_photos_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_booking_reviews ADD CONSTRAINT usr_booking_reviews_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_booking_status_history ADD CONSTRAINT usr_booking_status_history_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE CASCADE;
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_address_fk FOREIGN KEY (resident_address_id, resident_id) REFERENCES usr_resident_addresses(resident_address_id, resident_id);
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_aide_id_fkey FOREIGN KEY (aide_id) REFERENCES aide_aides(id);
ALTER TABLE public.usr_bookings ADD CONSTRAINT usr_bookings_service_category_id_fkey FOREIGN KEY (service_category_id) REFERENCES aide_service_categories(service_category_id);
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES usr_bookings(booking_id) ON DELETE RESTRICT;
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_payment_method_fkey FOREIGN KEY (payment_method) REFERENCES usr_payment_method_ref(payment_method) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_payment_status_fkey FOREIGN KEY (payment_status) REFERENCES usr_payment_status_ref(payment_status) ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE public.usr_payments ADD CONSTRAINT usr_payments_resident_id_fkey FOREIGN KEY (resident_id) REFERENCES usr_residents(resident_id) ON DELETE RESTRICT;
ALTER TABLE public.usr_resident_addresses ADD CONSTRAINT usr_resident_addresses_condo_building_id_fkey FOREIGN KEY (condo_building_id) REFERENCES usr_condominiums(condo_building_id);
ALTER TABLE public.usr_resident_addresses ADD CONSTRAINT usr_resident_addresses_resident_id_fkey FOREIGN KEY (resident_id) REFERENCES usr_residents(resident_id) ON DELETE CASCADE;
CREATE INDEX booking_charges_booking_idx ON public.usr_booking_charges USING btree (booking_id);
CREATE INDEX booking_offers_booking_idx ON public.usr_booking_offers USING btree (booking_id);
CREATE INDEX bookings_resident_created_idx ON public.usr_bookings USING btree (resident_id, created_at DESC);
CREATE INDEX idx_adm_disbursements_aide ON public.adm_disbursements USING btree (aide_id);
CREATE UNIQUE INDEX idx_adm_disbursements_booking_aide_active ON public.adm_disbursements USING btree (booking_id, aide_id) WHERE (deletion_date IS NULL);
CREATE INDEX idx_adm_disbursements_payroll ON public.adm_disbursements USING btree (payroll_id);
CREATE INDEX idx_adm_disbursements_unassigned ON public.adm_disbursements USING btree (creation_date) WHERE ((payroll_id IS NULL) AND (deletion_date IS NULL));
CREATE UNIQUE INDEX idx_adm_refunds_active_payment_ticket ON public.adm_refunds USING btree (ticket_id, payment_id) WHERE ((deletion_date IS NULL) AND (refund_status <> 'rejected'::citext));
CREATE INDEX idx_adm_refunds_active_status ON public.adm_refunds USING btree (refund_status, creation_date) WHERE (deletion_date IS NULL);
CREATE INDEX idx_adm_refunds_booking ON public.adm_refunds USING btree (booking_id);
CREATE INDEX idx_adm_refunds_payment ON public.adm_refunds USING btree (payment_id);
CREATE INDEX idx_adm_refunds_resident ON public.adm_refunds USING btree (resident_id);
CREATE INDEX idx_adm_refunds_ticket ON public.adm_refunds USING btree (ticket_id);
CREATE INDEX idx_adm_ticket_notes_ticket ON public.adm_ticket_notes USING btree (ticket_id, creation_date);
CREATE INDEX idx_adm_tickets_booking ON public.adm_tickets USING btree (booking_id);
CREATE INDEX idx_adm_tickets_of_aide ON public.adm_tickets USING btree (aide_id) WHERE ((ticket_user_type = 'aide'::text) AND (deletion_date IS NULL));
CREATE INDEX idx_adm_tickets_of_resident ON public.adm_tickets USING btree (resident_id) WHERE ((ticket_user_type = 'resident'::text) AND (deletion_date IS NULL));
CREATE INDEX idx_adm_tickets_status_assigned ON public.adm_tickets USING btree (ticket_status, assigned_employee_id);
CREATE INDEX idx_aide_condo_distances_aide_id ON public.aide_condo_distances USING btree (aide_id);
CREATE INDEX idx_booking_completion_photos_booking_id ON public.aide_booking_attachments USING btree (booking_id);
CREATE INDEX idx_usr_payments_booking ON public.usr_payments USING btree (booking_id);
CREATE UNIQUE INDEX idx_usr_payments_method_reference_number ON public.usr_payments USING btree (payment_method, reference_number) WHERE (reference_number IS NOT NULL);
CREATE INDEX idx_usr_payments_resident ON public.usr_payments USING btree (resident_id, created_at DESC);
CREATE INDEX idx_usr_payments_status ON public.usr_payments USING btree (payment_status);
CREATE INDEX usr_booking_messages_thread_idx ON public.usr_booking_messages USING btree (booking_id, aide_id, created_at);
CREATE INDEX usr_booking_offers_aide_accepted_idx ON public.usr_booking_offers USING btree (aide_id) WHERE (status = 'accepted'::text);
CREATE UNIQUE INDEX usr_booking_offers_one_accepted ON public.usr_booking_offers USING btree (booking_id) WHERE (status = 'accepted'::text);
CREATE INDEX usr_booking_status_history_booking_idx ON public.usr_booking_status_history USING btree (booking_id, changed_at);
CREATE INDEX usr_bookings_address_idx ON public.usr_bookings USING btree (resident_address_id);
CREATE INDEX usr_bookings_aide_idx ON public.usr_bookings USING btree (aide_id);
CREATE INDEX usr_bookings_open_idx ON public.usr_bookings USING btree (created_at) WHERE (status = ANY (ARRAY['Requested'::text, 'Pending Confirmation'::text]));
CREATE UNIQUE INDEX usr_resident_addresses_one_default ON public.usr_resident_addresses USING btree (resident_id) WHERE (is_default AND (NOT is_archived));
CREATE INDEX usr_resident_addresses_resident_idx ON public.usr_resident_addresses USING btree (resident_id);
CREATE VIEW public.usr_bookings_v AS  SELECT b.booking_id,
    b.resident_id,
    b.service_type,
    b.booking_type,
    b.status,
    b.scheduled_for,
    b.description,
    b.price_offer,
    b.created_at,
    b.updated_at,
    b.symptoms,
    b.base_price,
    b.aide_id,
    b.agreed_price,
    b.eta_minutes,
    b.payment_method,
    b.cancel_reason,
    b.resident_address_id,
    b.service_category_id,
    a.condo_building_id,
    c.name AS condo_name,
    concat_ws(', '::text, NULLIF((a.tower)::text, ''::text), NULLIF((a.floor)::text, ''::text), a.unit_number) AS unit_label,
    ch.charges_total,
    (b.agreed_price + ch.charges_total) AS total_amount,
    ( SELECT max(h.changed_at) AS max
           FROM usr_booking_status_history h
          WHERE ((h.booking_id = b.booking_id) AND (h.to_status = 'In Progress'::text))) AS started_at,
    ( SELECT max(h.changed_at) AS max
           FROM usr_booking_status_history h
          WHERE ((h.booking_id = b.booking_id) AND (h.to_status = 'Completed'::text))) AS completed_at
   FROM (((usr_bookings b
     JOIN usr_resident_addresses a ON ((a.resident_address_id = b.resident_address_id)))
     JOIN usr_condominiums c ON ((c.condo_building_id = a.condo_building_id)))
     CROSS JOIN LATERAL ( SELECT (COALESCE(sum(x.amount), (0)::numeric))::numeric(10,2) AS charges_total
           FROM usr_booking_charges x
          WHERE ((x.booking_id = b.booking_id) AND (x.status = 'approved'::text))) ch);
CREATE TRIGGER trg_adm_disbursements_code BEFORE INSERT ON public.adm_disbursements FOR EACH ROW EXECUTE FUNCTION assign_daily_code('DB');
CREATE TRIGGER trg_adm_disbursements_handle_disbursements BEFORE INSERT OR UPDATE ON public.adm_disbursements FOR EACH ROW EXECUTE FUNCTION adm_handle_disbursement();
CREATE TRIGGER trg_adm_disbursements_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_disbursements FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trg_adm_disbursements_sync_payroll_totals AFTER INSERT OR DELETE OR UPDATE ON public.adm_disbursements FOR EACH ROW EXECUTE FUNCTION adm_disbursements_sync_payroll_totals();
CREATE TRIGGER trg_adm_employees_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_employees FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trg_adm_payrolls_code BEFORE INSERT ON public.adm_payrolls FOR EACH ROW EXECUTE FUNCTION assign_daily_code('PR');
CREATE TRIGGER trg_adm_payrolls_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_payrolls FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trg_adm_payrolls_restrict_bad_edits BEFORE INSERT OR UPDATE ON public.adm_payrolls FOR EACH ROW EXECUTE FUNCTION adm_payrolls_restrict_bad_edits();
CREATE TRIGGER trg_adm_refunds_code BEFORE INSERT ON public.adm_refunds FOR EACH ROW EXECUTE FUNCTION assign_daily_code('RFD');
CREATE TRIGGER trg_adm_refunds_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_refunds FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trg_adm_ticket_notes_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_ticket_notes FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trg_adm_tickets_code BEFORE INSERT ON public.adm_tickets FOR EACH ROW EXECUTE FUNCTION assign_daily_code('TKT');
CREATE TRIGGER trg_adm_tickets_handle_soft_delete BEFORE INSERT OR UPDATE ON public.adm_tickets FOR EACH ROW EXECUTE FUNCTION adm_handle_soft_delete();
CREATE TRIGGER trigger_sync_aide_service_category_names BEFORE INSERT OR UPDATE OF aide_id, service_category_id ON public.aide_aides_service_categories FOR EACH ROW EXECUTE FUNCTION sync_aide_service_category_names();
CREATE TRIGGER usr_booking_charges_touch BEFORE UPDATE ON public.usr_booking_charges FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
CREATE TRIGGER usr_booking_offers_touch BEFORE UPDATE ON public.usr_booking_offers FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
CREATE TRIGGER trg_usr_bookings_auto_disbursement AFTER UPDATE ON public.usr_bookings FOR EACH ROW EXECUTE FUNCTION usr_bookings_auto_disbursement();
CREATE TRIGGER trg_usr_bookings_code BEFORE INSERT ON public.usr_bookings FOR EACH ROW EXECUTE FUNCTION assign_daily_code('BK');
CREATE TRIGGER usr_bookings_status_insert AFTER INSERT ON public.usr_bookings FOR EACH ROW EXECUTE FUNCTION usr_log_booking_status();
CREATE TRIGGER usr_bookings_status_update AFTER UPDATE OF status ON public.usr_bookings FOR EACH ROW WHEN ((old.status IS DISTINCT FROM new.status)) EXECUTE FUNCTION usr_log_booking_status();
CREATE TRIGGER usr_bookings_touch BEFORE UPDATE ON public.usr_bookings FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
CREATE TRIGGER usr_condominiums_touch BEFORE UPDATE ON public.usr_condominiums FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
CREATE TRIGGER trg_user_payments_handle_change BEFORE INSERT OR UPDATE ON public.usr_payments FOR EACH ROW EXECUTE FUNCTION usr_payments_handle_change();
CREATE TRIGGER trg_usr_payments_auto_disbursement AFTER INSERT OR UPDATE ON public.usr_payments FOR EACH ROW EXECUTE FUNCTION usr_payments_auto_disbursement();
CREATE TRIGGER usr_resident_addresses_touch BEFORE UPDATE ON public.usr_resident_addresses FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
CREATE TRIGGER usr_residents_touch BEFORE UPDATE ON public.usr_residents FOR EACH ROW EXECUTE FUNCTION usr_touch_updated_at();
ALTER TABLE public.adm_disbursements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_employee_role_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_payroll_status_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_payrolls ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_refund_status_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_refunds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_ticket_category_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_ticket_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_ticket_status_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.adm_tickets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_aides ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_aides_category ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_aides_service_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_booking_attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_condo_distances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_condominium_accreditations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_service_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aide_service_prices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_code_counters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_booking_charges ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_booking_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_booking_offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_booking_reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_booking_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_condominiums ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_payment_method_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_payment_status_ref ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_resident_addresses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usr_residents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.var_conname ENABLE ROW LEVEL SECURITY;
INSERT INTO public.adm_employee_role_ref (employee_role) SELECT employee_role FROM json_populate_recordset(NULL::public.adm_employee_role_ref, '[{"employee_role":"disbursement"}, 
 {"employee_role":"support"}, 
 {"employee_role":"platform"}]');
INSERT INTO public.adm_payroll_status_ref (payroll_status) SELECT payroll_status FROM json_populate_recordset(NULL::public.adm_payroll_status_ref, '[{"payroll_status":"processed"}, 
 {"payroll_status":"pending"}, 
 {"payroll_status":"draft"}]');
INSERT INTO public.adm_refund_status_ref (refund_status) SELECT refund_status FROM json_populate_recordset(NULL::public.adm_refund_status_ref, '[{"refund_status":"processed"}, 
 {"refund_status":"pending"}, 
 {"refund_status":"approved"}, 
 {"refund_status":"rejected"}]');
INSERT INTO public.adm_ticket_category_ref (ticket_category) SELECT ticket_category FROM json_populate_recordset(NULL::public.adm_ticket_category_ref, '[{"ticket_category":"aide_behavior"}, 
 {"ticket_category":"booking_issue"}, 
 {"ticket_category":"property_access_issue"}, 
 {"ticket_category":"incomplete_repair"}, 
 {"ticket_category":"payment_issue"}, 
 {"ticket_category":"other"}]');
INSERT INTO public.adm_ticket_status_ref (ticket_status) SELECT ticket_status FROM json_populate_recordset(NULL::public.adm_ticket_status_ref, '[{"ticket_status":"review"}, 
 {"ticket_status":"open"}, 
 {"ticket_status":"closed"}, 
 {"ticket_status":"resolved"}]');
INSERT INTO public.usr_payment_method_ref (payment_method) SELECT payment_method FROM json_populate_recordset(NULL::public.usr_payment_method_ref, '[{"payment_method":"bank_transfer"}, 
 {"payment_method":"cash"}, 
 {"payment_method":"gcash"}, 
 {"payment_method":"maya"}, 
 {"payment_method":"card"}]');
INSERT INTO public.usr_payment_status_ref (payment_status) SELECT payment_status FROM json_populate_recordset(NULL::public.usr_payment_status_ref, '[{"payment_status":"failed"}, 
 {"payment_status":"pending"}, 
 {"payment_status":"refunded"}, 
 {"payment_status":"partially_refunded"}, 
 {"payment_status":"paid"}]');
INSERT INTO public.aide_service_categories (service_category_id, name, description, sort_order, is_active) SELECT service_category_id, name, description, sort_order, is_active FROM json_populate_recordset(NULL::public.aide_service_categories, '[{"service_category_id":"d811a2dc-e982-486b-b859-c71cacb428f4","name":"Electrical","description":"Outlets, switches, breakers, lights and wiring","sort_order":2,"is_active":true}, 
 {"service_category_id":"4b8a58f8-596c-43f1-b9f1-23264d093489","name":"Cleaning","description":"Unit cleaning, deep cleaning and aircon cleaning","sort_order":3,"is_active":true}, 
 {"service_category_id":"8ec401b6-79e1-45a1-92dc-c0397611fd0f","name":"Repairs","description":"Doors, cabinets, walls, furniture and windows","sort_order":4,"is_active":true}, 
 {"service_category_id":"d8606afa-347b-4ce5-a763-9c373e1fae5b","name":"Locks","description":"Lockouts, lock changes and smart locks","sort_order":5,"is_active":true}, 
 {"service_category_id":"42a4ce1b-9b7b-41f9-a52f-6c5bf194dc63","name":"Moving","description":"Boxes, furniture and whole-unit moves","sort_order":6,"is_active":true}, 
 {"service_category_id":"f07a866b-e00b-4c6d-8a6c-b8d5ed0b205a","name":"Plumbing","description":"Leaks, clogged drains, low water pressure, toilets","sort_order":1,"is_active":true}]');
INSERT INTO public.aide_service_prices (service_category_id, service_type, base_price) SELECT service_category_id, service_type, base_price FROM json_populate_recordset(NULL::public.aide_service_prices, '[{"service_category_id":"f07a866b-e00b-4c6d-8a6c-b8d5ed0b205a","service_type":"CHECKUP","base_price":250.00}, 
 {"service_category_id":"f07a866b-e00b-4c6d-8a6c-b8d5ed0b205a","service_type":"MAJOR","base_price":800.00}, 
 {"service_category_id":"d811a2dc-e982-486b-b859-c71cacb428f4","service_type":"CHECKUP","base_price":300.00}, 
 {"service_category_id":"d811a2dc-e982-486b-b859-c71cacb428f4","service_type":"STANDARD","base_price":550.00}, 
 {"service_category_id":"d811a2dc-e982-486b-b859-c71cacb428f4","service_type":"MAJOR","base_price":1200.00}, 
 {"service_category_id":"4b8a58f8-596c-43f1-b9f1-23264d093489","service_type":"CHECKUP","base_price":800.00}, 
 {"service_category_id":"4b8a58f8-596c-43f1-b9f1-23264d093489","service_type":"STANDARD","base_price":1200.00}, 
 {"service_category_id":"4b8a58f8-596c-43f1-b9f1-23264d093489","service_type":"MAJOR","base_price":1700.00}, 
 {"service_category_id":"8ec401b6-79e1-45a1-92dc-c0397611fd0f","service_type":"CHECKUP","base_price":400.00}, 
 {"service_category_id":"8ec401b6-79e1-45a1-92dc-c0397611fd0f","service_type":"STANDARD","base_price":700.00}, 
 {"service_category_id":"8ec401b6-79e1-45a1-92dc-c0397611fd0f","service_type":"MAJOR","base_price":1800.00}, 
 {"service_category_id":"d8606afa-347b-4ce5-a763-9c373e1fae5b","service_type":"CHECKUP","base_price":650.00}, 
 {"service_category_id":"d8606afa-347b-4ce5-a763-9c373e1fae5b","service_type":"STANDARD","base_price":900.00}, 
 {"service_category_id":"d8606afa-347b-4ce5-a763-9c373e1fae5b","service_type":"MAJOR","base_price":1500.00}, 
 {"service_category_id":"42a4ce1b-9b7b-41f9-a52f-6c5bf194dc63","service_type":"CHECKUP","base_price":1500.00}, 
 {"service_category_id":"42a4ce1b-9b7b-41f9-a52f-6c5bf194dc63","service_type":"STANDARD","base_price":3500.00}, 
 {"service_category_id":"42a4ce1b-9b7b-41f9-a52f-6c5bf194dc63","service_type":"MAJOR","base_price":6000.00}, 
 {"service_category_id":"f07a866b-e00b-4c6d-8a6c-b8d5ed0b205a","service_type":"STANDARD","base_price":350.00}]');
INSERT INTO public.usr_condominiums (condo_building_id, name, street_number, street, barangay, city, province, country, latitude, longitude, is_accredited, created_at, updated_at) SELECT condo_building_id, name, street_number, street, barangay, city, province, country, latitude, longitude, is_accredited, created_at, updated_at FROM json_populate_recordset(NULL::public.usr_condominiums, '[{"condo_building_id":"7fabefd7-2d66-4cfe-b017-228210f407a7","name":"Avida Towers Prime Taft","street_number":"","street":"Taft Ave","barangay":"","city":"Pasay City","province":"Metro Manila","country":"Philippines","latitude":null,"longitude":null,"is_accredited":true,"created_at":"2026-11-17T11:38:02.328214+00:00","updated_at":"2026-11-19T16:18:18.613725+00:00"}]');
CREATE POLICY "allow auth insert for disbursement and platform role on adm_dis" ON public.adm_disbursements AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (processed_date IS NULL) AND ((payroll_id IS NULL) OR (EXISTS ( SELECT 1
   FROM adm_payrolls p
  WHERE ((p.payroll_id = adm_disbursements.payroll_id) AND (p.deletion_date IS NULL) AND (p.payroll_status <> 'processed'::citext)))))));
CREATE POLICY "allow auth select for aide on processed on adm_disbursements" ON public.adm_disbursements AS PERMISSIVE FOR SELECT TO authenticated USING (((aide_id = ( SELECT auth.uid() AS uid)) AND (processed_date IS NOT NULL) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for disbursement and platform role on adm_dis" ON public.adm_disbursements AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth update for disbursement and platform role on adm_dis" ON public.adm_disbursements AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (processed_date IS NULL) AND (deletion_date IS NULL))) WITH CHECK (has_adm_role(ARRAY['disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth all for platform role on adm_employee_role_ref" ON public.adm_employee_role_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth employee select for adm_employees" ON public.adm_employees AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth insert for platform role on adm_employees" ON public.adm_employees AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth update for platform role on adm_employees" ON public.adm_employees AS PERMISSIVE FOR UPDATE TO authenticated USING ((deletion_date IS NULL)) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth all for platform role on adm_employee_role_ref" ON public.adm_payroll_status_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth employee select for adm_payroll_status_ref" ON public.adm_payroll_status_ref AS PERMISSIVE FOR SELECT TO authenticated USING (has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth insert for disbursement and platform role on drafts " ON public.adm_payrolls AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (payroll_status = 'draft'::citext) AND (approved_by IS NULL) AND (approval_date IS NULL)));
CREATE POLICY "allow auth select for disbursement and platform role on adm_pay" ON public.adm_payrolls AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth update for disbursement and platform role on process" ON public.adm_payrolls AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (payroll_status <> 'processed'::citext) AND (deletion_date IS NULL))) WITH CHECK (has_adm_role(ARRAY['disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth all for platform role on adm_refund_status_ref" ON public.adm_refund_status_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for adm_refund_status_ref" ON public.adm_refund_status_ref AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "allow auth insert for employees on pending on adm_refunds" ON public.adm_refunds AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) AND (refund_status = 'pending'::citext) AND (requested_by = ( SELECT auth.uid() AS uid)) AND (approved_by IS NULL) AND (approval_date IS NULL) AND (processed_by IS NULL) AND (processed_date IS NULL) AND (refund_reference_number IS NULL) AND (EXISTS ( SELECT 1
   FROM adm_tickets t
  WHERE ((t.ticket_id = adm_refunds.ticket_id) AND (t.booking_id = adm_refunds.booking_id) AND (t.deletion_date IS NULL)))) AND (EXISTS ( SELECT 1
   FROM usr_payments p
  WHERE ((p.payment_id = adm_refunds.payment_id) AND (p.booking_id = adm_refunds.booking_id) AND (p.resident_id = adm_refunds.resident_id) AND (p.payment_status = ANY (ARRAY['paid'::citext, 'partially_refunded'::citext])))))));
CREATE POLICY "allow auth select for employees on adm_refunds" ON public.adm_refunds AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for residents on adm_refunds" ON public.adm_refunds AS PERMISSIVE FOR SELECT TO authenticated USING (((resident_id = ( SELECT auth.uid() AS uid)) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth update for disbursement and platform on adm_refunds" ON public.adm_refunds AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text, 'platform'::text]) AND (refund_status <> ALL (ARRAY['processed'::citext, 'rejected'::citext])) AND (deletion_date IS NULL))) WITH CHECK (has_adm_role(ARRAY['disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth update for support on pending on adm_refunds" ON public.adm_refunds AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['support'::text]) AND (refund_status = 'pending'::citext) AND (deletion_date IS NULL))) WITH CHECK ((has_adm_role(ARRAY['support'::text]) AND (refund_status = 'pending'::citext) AND (approved_by IS NULL) AND (approval_date IS NULL) AND (processed_by IS NULL) AND (processed_date IS NULL) AND (refund_reference_number IS NULL)));
CREATE POLICY "allow auth all for platform role on adm_ticket_category_ref" ON public.adm_ticket_category_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for adm_ticket_category_ref" ON public.adm_ticket_category_ref AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "allow auth insert for support and platform role on adm_ticket_n" ON public.adm_ticket_notes AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (employee_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM adm_tickets t
  WHERE ((t.ticket_id = adm_ticket_notes.ticket_id) AND (t.deletion_date IS NULL))))));
CREATE POLICY "allow auth select for disbursement role on payment issues on ad" ON public.adm_ticket_notes AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text]) AND (EXISTS ( SELECT 1
   FROM adm_tickets t
  WHERE ((t.ticket_id = adm_ticket_notes.ticket_id) AND (t.ticket_category = 'payment_issue'::citext) AND (t.deletion_date IS NULL)))) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for support and platform role on adm_ticket_n" ON public.adm_ticket_notes AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth update for support and platform role on adm_ticket_n" ON public.adm_ticket_notes AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (employee_id = ( SELECT auth.uid() AS uid)) AND (deletion_date IS NULL))) WITH CHECK ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (employee_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY "allow auth all for platform role on adm_ticket_status_ref" ON public.adm_ticket_status_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for adm_ticket_status_ref" ON public.adm_ticket_status_ref AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "allow auth insert for aides on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((ticket_user_type = 'aide'::text) AND (aide_id = ( SELECT auth.uid() AS uid)) AND (ticket_status = 'open'::citext) AND (assigned_employee_id IS NULL) AND (resolve_date IS NULL)));
CREATE POLICY "allow auth insert for residents on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((ticket_user_type = 'resident'::text) AND (resident_id = ( SELECT auth.uid() AS uid)) AND (ticket_status = 'open'::citext) AND (assigned_employee_id IS NULL) AND (resolve_date IS NULL)));
CREATE POLICY "allow auth insert for support and platform role on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_adm_role(ARRAY['support'::text, 'platform'::text]));
CREATE POLICY "allow auth select for aides on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR SELECT TO authenticated USING (((ticket_user_type = 'aide'::text) AND (aide_id = ( SELECT auth.uid() AS uid)) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for disbursement role on payment issues on ad" ON public.adm_tickets AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['disbursement'::text]) AND (ticket_category = 'payment_issue'::citext) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for residents on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR SELECT TO authenticated USING (((ticket_user_type = 'resident'::text) AND (resident_id = ( SELECT auth.uid() AS uid)) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth select for support and platform role on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (deletion_date IS NULL)));
CREATE POLICY "allow auth update for support and platform role on adm_tickets" ON public.adm_tickets AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) AND (deletion_date IS NULL))) WITH CHECK (has_adm_role(ARRAY['support'::text, 'platform'::text]));
CREATE POLICY "Aides can read own profile" ON public.aide_aides AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.uid() = id));
CREATE POLICY "Aides can update own profile" ON public.aide_aides AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = id)) WITH CHECK ((auth.uid() = id));
CREATE POLICY "Allow public read access" ON public.aide_aides AS PERMISSIVE FOR SELECT TO PUBLIC USING (true);
CREATE POLICY "Inserting an Aide" ON public.aide_aides AS PERMISSIVE FOR INSERT TO PUBLIC WITH CHECK (true);
CREATE POLICY "Aides can delete their own service Categories" ON public.aide_aides_service_categories AS PERMISSIVE FOR DELETE TO authenticated USING ((auth.uid() = aide_id));
CREATE POLICY "Aides can insert their own service Categories" ON public.aide_aides_service_categories AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.uid() = aide_id));
CREATE POLICY "Aides can read their own service Categories" ON public.aide_aides_service_categories AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.uid() = aide_id));
CREATE POLICY "Aides can update their own service Categories" ON public.aide_aides_service_categories AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = aide_id)) WITH CHECK ((auth.uid() = aide_id));
CREATE POLICY "Aides can insert own location" ON public.aide_locations AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((auth.uid() = aide_id));
CREATE POLICY "Aides can read own location" ON public.aide_locations AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.uid() = aide_id));
CREATE POLICY "Aides can update own location" ON public.aide_locations AS PERMISSIVE FOR UPDATE TO authenticated USING ((auth.uid() = aide_id)) WITH CHECK ((auth.uid() = aide_id));
CREATE POLICY "Residents can read assigned active aide location" ON public.aide_locations AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.aide_id = aide_locations.aide_id) AND (b.resident_id = auth.uid()) AND (b.status = ANY (ARRAY['Accepted'::text, 'Confirmed'::text, 'On the way'::text, 'Arrived'::text, 'In Progress'::text]))))));
CREATE POLICY aide_side_manage_locations ON public.aide_locations AS PERMISSIVE FOR ALL TO aide_side USING (true) WITH CHECK (true);
CREATE POLICY "Authenticated can read service categories" ON public.aide_service_categories AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "Aides can delete own booking charges" ON public.usr_booking_charges AS PERMISSIVE FOR DELETE TO authenticated USING (EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_charges.booking_id) AND (b.aide_id = auth.uid()))));
CREATE POLICY "Aides can insert own booking charges" ON public.usr_booking_charges AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_charges.booking_id) AND (b.aide_id = auth.uid()))));
CREATE POLICY "Aides can read own booking charges" ON public.usr_booking_charges AS PERMISSIVE FOR SELECT TO authenticated USING (EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_charges.booking_id) AND (b.aide_id = auth.uid()))));
CREATE POLICY "Aides can read their booking messages" ON public.usr_booking_messages AS PERMISSIVE FOR SELECT TO authenticated USING ((aide_id = auth.uid()));
CREATE POLICY "Aides can send messages on their bookings" ON public.usr_booking_messages AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((aide_id = auth.uid()) AND (sender = 'aide'::text)));
CREATE POLICY "Allow anon select offers" ON public.usr_booking_offers AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Allow anon update offers" ON public.usr_booking_offers AS PERMISSIVE FOR UPDATE TO anon, authenticated USING (true) WITH CHECK (true);
CREATE POLICY "Strict aide offer insert" ON public.usr_booking_offers AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((aide_id = auth.uid()));
CREATE POLICY "Strict aide offer select" ON public.usr_booking_offers AS PERMISSIVE FOR SELECT TO authenticated USING (((aide_id = auth.uid()) OR (EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_offers.booking_id) AND (b.resident_id = auth.uid()))))));
CREATE POLICY "Strict aide offer update" ON public.usr_booking_offers AS PERMISSIVE FOR UPDATE TO authenticated USING ((aide_id = auth.uid())) WITH CHECK ((aide_id = auth.uid()));
CREATE POLICY aide_side_read_offers ON public.usr_booking_offers AS PERMISSIVE FOR SELECT TO aide_side USING (true);
CREATE POLICY excalibur_test_delete ON public.usr_booking_offers AS PERMISSIVE FOR DELETE TO aide_side USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_offers.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY excalibur_test_select ON public.usr_booking_offers AS PERMISSIVE FOR SELECT TO aide_side USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_offers.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY excalibur_test_update ON public.usr_booking_offers AS PERMISSIVE FOR UPDATE TO aide_side USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_offers.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_offers.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY excalibur_test_delete ON public.usr_booking_status_history AS PERMISSIVE FOR DELETE TO aide_side USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_status_history.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY excalibur_test_insert ON public.usr_booking_status_history AS PERMISSIVE FOR INSERT TO aide_side WITH CHECK ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_status_history.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY excalibur_test_select ON public.usr_booking_status_history AS PERMISSIVE FOR SELECT TO aide_side USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_booking_status_history.booking_id) AND (b.description ~~ 'EXCALIBUR%'::text)))));
CREATE POLICY "Aides can read assigned bookings" ON public.usr_bookings AS PERMISSIVE FOR SELECT TO authenticated USING ((auth.uid() = aide_id));
CREATE POLICY "Aides can update their assigned bookings" ON public.usr_bookings AS PERMISSIVE FOR UPDATE TO authenticated USING ((aide_id = auth.uid())) WITH CHECK ((aide_id = auth.uid()));
CREATE POLICY "Aides can view their assigned bookings" ON public.usr_bookings AS PERMISSIVE FOR SELECT TO authenticated USING ((aide_id = auth.uid()));
CREATE POLICY aide_side_read_bookings ON public.usr_bookings AS PERMISSIVE FOR SELECT TO aide_side USING (true);
CREATE POLICY "allow auth select for self or employee on usr_bookings" ON public.usr_bookings AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) OR (resident_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY "allow auth update for self or support or platform on usr_bookin" ON public.usr_bookings AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) OR (resident_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY excalibur_test_delete ON public.usr_bookings AS PERMISSIVE FOR DELETE TO aide_side USING ((description ~~ 'EXCALIBUR%'::text));
CREATE POLICY excalibur_test_insert ON public.usr_bookings AS PERMISSIVE FOR INSERT TO aide_side WITH CHECK ((description ~~ 'EXCALIBUR%'::text));
CREATE POLICY excalibur_test_select ON public.usr_bookings AS PERMISSIVE FOR SELECT TO aide_side USING ((description ~~ 'EXCALIBUR%'::text));
CREATE POLICY "Authenticated can read condominiums" ON public.usr_condominiums AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY aide_side_read_condominiums ON public.usr_condominiums AS PERMISSIVE FOR SELECT TO aide_side USING (true);
CREATE POLICY "allow auth insert for platform on usr_condominiums" ON public.usr_condominiums AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth select for resident or employee on usr_condominiums" ON public.usr_condominiums AS PERMISSIVE FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM usr_residents r
  WHERE (r.resident_id = ( SELECT auth.uid() AS uid)))) OR has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text])));
CREATE POLICY "allow auth all for platform role on usr_payment_method_ref" ON public.usr_payment_method_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for usr_payment_method_ref" ON public.usr_payment_method_ref AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "allow auth all for platform role on usr_payment_status_ref" ON public.usr_payment_status_ref AS PERMISSIVE FOR ALL TO authenticated USING (has_adm_role(ARRAY['platform'::text])) WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for usr_payment_status_ref" ON public.usr_payment_status_ref AS PERMISSIVE FOR SELECT TO authenticated USING (true);
CREATE POLICY "allow auth insert for disbursement and platform on usr_payments" ON public.usr_payments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_adm_role(ARRAY['disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth insert for residents pending on usr_payments" ON public.usr_payments AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((resident_id = ( SELECT auth.uid() AS uid)) AND (payment_status = 'pending'::citext) AND (paid_at IS NULL) AND (reference_number IS NULL) AND (EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_payments.booking_id) AND (b.resident_id = ( SELECT auth.uid() AS uid)))))));
CREATE POLICY "allow auth select for aides' bookings on usr_payments" ON public.usr_payments AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.booking_id = usr_payments.booking_id) AND (b.aide_id = ( SELECT auth.uid() AS uid))))));
CREATE POLICY "allow auth select for employees on usr_payments" ON public.usr_payments AS PERMISSIVE FOR SELECT TO authenticated USING (has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]));
CREATE POLICY "allow auth select for residents on usr_payments" ON public.usr_payments AS PERMISSIVE FOR SELECT TO authenticated USING ((resident_id = ( SELECT auth.uid() AS uid)));
CREATE POLICY "allow auth update for disbursement and platform on usr_payments" ON public.usr_payments AS PERMISSIVE FOR UPDATE TO authenticated USING (has_adm_role(ARRAY['disbursement'::text, 'platform'::text])) WITH CHECK (has_adm_role(ARRAY['disbursement'::text, 'platform'::text]));
CREATE POLICY "Aides can read addresses for assigned bookings" ON public.usr_resident_addresses AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM usr_bookings b
  WHERE ((b.resident_address_id = usr_resident_addresses.resident_address_id) AND (b.aide_id = auth.uid())))));
CREATE POLICY "allow auth select for self or employee on usr_resident_addresse" ON public.usr_resident_addresses AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) OR (resident_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY "allow auth update for self on usr_resident_addresses" ON public.usr_resident_addresses AS PERMISSIVE FOR UPDATE TO authenticated USING ((resident_id = ( SELECT auth.uid() AS uid)));
CREATE POLICY volatile_test_address_delete ON public.usr_resident_addresses AS PERMISSIVE FOR DELETE TO aide_side USING ((resident_id IN ( SELECT r.resident_id
   FROM usr_residents r
  WHERE (r.username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])))));
CREATE POLICY volatile_test_address_insert ON public.usr_resident_addresses AS PERMISSIVE FOR INSERT TO aide_side WITH CHECK ((resident_id IN ( SELECT r.resident_id
   FROM usr_residents r
  WHERE (r.username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])))));
CREATE POLICY volatile_test_address_select ON public.usr_resident_addresses AS PERMISSIVE FOR SELECT TO aide_side USING ((resident_id IN ( SELECT r.resident_id
   FROM usr_residents r
  WHERE (r.username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])))));
CREATE POLICY "allow auth insert for platform on usr_residents" ON public.usr_residents AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_adm_role(ARRAY['platform'::text]));
CREATE POLICY "allow auth select for self or an employee on usr_residents" ON public.usr_residents AS PERMISSIVE FOR SELECT TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'disbursement'::text, 'platform'::text]) OR (resident_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY "allow auth update for self or support or platform on usr_reside" ON public.usr_residents AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_adm_role(ARRAY['support'::text, 'platform'::text]) OR (resident_id = ( SELECT auth.uid() AS uid))));
CREATE POLICY volatile_test_resident_delete ON public.usr_residents AS PERMISSIVE FOR DELETE TO aide_side USING ((username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])));
CREATE POLICY volatile_test_resident_insert ON public.usr_residents AS PERMISSIVE FOR INSERT TO aide_side WITH CHECK ((username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])));
CREATE POLICY volatile_test_resident_select ON public.usr_residents AS PERMISSIVE FOR SELECT TO aide_side USING ((username = ANY (ARRAY['AideSideQAUserDummy'::text, 'AideSideQASmokeUserDummy'::text])));
COMMENT ON TABLE public.aide_aides_service_categories IS 'Contains which service categories each aid can cater to';
REVOKE ALL ON TABLE public.adm_disbursements FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_disbursements TO anon;
GRANT DELETE ON TABLE public.adm_disbursements TO authenticated;
GRANT DELETE ON TABLE public.adm_disbursements TO service_role;
GRANT DELETE ON TABLE public.adm_disbursements TO user_side;
GRANT DELETE ON TABLE public.adm_disbursements TO admin_side;
GRANT DELETE ON TABLE public.adm_disbursements TO aide_side;
GRANT INSERT ON TABLE public.adm_disbursements TO anon;
GRANT INSERT ON TABLE public.adm_disbursements TO authenticated;
GRANT INSERT ON TABLE public.adm_disbursements TO service_role;
GRANT INSERT ON TABLE public.adm_disbursements TO user_side;
GRANT INSERT ON TABLE public.adm_disbursements TO admin_side;
GRANT INSERT ON TABLE public.adm_disbursements TO aide_side;
GRANT REFERENCES ON TABLE public.adm_disbursements TO anon;
GRANT REFERENCES ON TABLE public.adm_disbursements TO authenticated;
GRANT REFERENCES ON TABLE public.adm_disbursements TO service_role;
GRANT SELECT ON TABLE public.adm_disbursements TO anon;
GRANT SELECT ON TABLE public.adm_disbursements TO authenticated;
GRANT SELECT ON TABLE public.adm_disbursements TO service_role;
GRANT SELECT ON TABLE public.adm_disbursements TO user_side;
GRANT SELECT ON TABLE public.adm_disbursements TO admin_side;
GRANT SELECT ON TABLE public.adm_disbursements TO aide_side;
GRANT TRIGGER ON TABLE public.adm_disbursements TO anon;
GRANT TRIGGER ON TABLE public.adm_disbursements TO authenticated;
GRANT TRIGGER ON TABLE public.adm_disbursements TO service_role;
GRANT TRUNCATE ON TABLE public.adm_disbursements TO anon;
GRANT TRUNCATE ON TABLE public.adm_disbursements TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_disbursements TO service_role;
GRANT UPDATE ON TABLE public.adm_disbursements TO anon;
GRANT UPDATE ON TABLE public.adm_disbursements TO authenticated;
GRANT UPDATE ON TABLE public.adm_disbursements TO service_role;
GRANT UPDATE ON TABLE public.adm_disbursements TO user_side;
GRANT UPDATE ON TABLE public.adm_disbursements TO admin_side;
GRANT UPDATE ON TABLE public.adm_disbursements TO aide_side;
REVOKE ALL ON TABLE public.adm_employee_role_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO anon;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO service_role;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO user_side;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO admin_side;
GRANT DELETE ON TABLE public.adm_employee_role_ref TO aide_side;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO anon;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO service_role;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO user_side;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO admin_side;
GRANT INSERT ON TABLE public.adm_employee_role_ref TO aide_side;
GRANT REFERENCES ON TABLE public.adm_employee_role_ref TO anon;
GRANT REFERENCES ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT REFERENCES ON TABLE public.adm_employee_role_ref TO service_role;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO anon;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO service_role;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO user_side;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO admin_side;
GRANT SELECT ON TABLE public.adm_employee_role_ref TO aide_side;
GRANT TRIGGER ON TABLE public.adm_employee_role_ref TO anon;
GRANT TRIGGER ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT TRIGGER ON TABLE public.adm_employee_role_ref TO service_role;
GRANT TRUNCATE ON TABLE public.adm_employee_role_ref TO anon;
GRANT TRUNCATE ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_employee_role_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO anon;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO authenticated;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO user_side;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO admin_side;
GRANT UPDATE ON TABLE public.adm_employee_role_ref TO aide_side;
REVOKE ALL ON TABLE public.adm_employees FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_employees TO anon;
GRANT DELETE ON TABLE public.adm_employees TO authenticated;
GRANT DELETE ON TABLE public.adm_employees TO service_role;
GRANT DELETE ON TABLE public.adm_employees TO user_side;
GRANT DELETE ON TABLE public.adm_employees TO admin_side;
GRANT DELETE ON TABLE public.adm_employees TO aide_side;
GRANT INSERT ON TABLE public.adm_employees TO anon;
GRANT INSERT ON TABLE public.adm_employees TO authenticated;
GRANT INSERT ON TABLE public.adm_employees TO service_role;
GRANT INSERT ON TABLE public.adm_employees TO user_side;
GRANT INSERT ON TABLE public.adm_employees TO admin_side;
GRANT INSERT ON TABLE public.adm_employees TO aide_side;
GRANT REFERENCES ON TABLE public.adm_employees TO anon;
GRANT REFERENCES ON TABLE public.adm_employees TO authenticated;
GRANT REFERENCES ON TABLE public.adm_employees TO service_role;
GRANT SELECT ON TABLE public.adm_employees TO anon;
GRANT SELECT ON TABLE public.adm_employees TO authenticated;
GRANT SELECT ON TABLE public.adm_employees TO service_role;
GRANT SELECT ON TABLE public.adm_employees TO user_side;
GRANT SELECT ON TABLE public.adm_employees TO admin_side;
GRANT SELECT ON TABLE public.adm_employees TO aide_side;
GRANT TRIGGER ON TABLE public.adm_employees TO anon;
GRANT TRIGGER ON TABLE public.adm_employees TO authenticated;
GRANT TRIGGER ON TABLE public.adm_employees TO service_role;
GRANT TRUNCATE ON TABLE public.adm_employees TO anon;
GRANT TRUNCATE ON TABLE public.adm_employees TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_employees TO service_role;
GRANT UPDATE ON TABLE public.adm_employees TO anon;
GRANT UPDATE ON TABLE public.adm_employees TO authenticated;
GRANT UPDATE ON TABLE public.adm_employees TO service_role;
GRANT UPDATE ON TABLE public.adm_employees TO user_side;
GRANT UPDATE ON TABLE public.adm_employees TO admin_side;
GRANT UPDATE ON TABLE public.adm_employees TO aide_side;
REVOKE ALL ON TABLE public.adm_payroll_status_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO anon;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO user_side;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO admin_side;
GRANT DELETE ON TABLE public.adm_payroll_status_ref TO aide_side;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO anon;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO user_side;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO admin_side;
GRANT INSERT ON TABLE public.adm_payroll_status_ref TO aide_side;
GRANT REFERENCES ON TABLE public.adm_payroll_status_ref TO anon;
GRANT REFERENCES ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT REFERENCES ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO anon;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO user_side;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO admin_side;
GRANT SELECT ON TABLE public.adm_payroll_status_ref TO aide_side;
GRANT TRIGGER ON TABLE public.adm_payroll_status_ref TO anon;
GRANT TRIGGER ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT TRIGGER ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT TRUNCATE ON TABLE public.adm_payroll_status_ref TO anon;
GRANT TRUNCATE ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO anon;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO authenticated;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO user_side;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO admin_side;
GRANT UPDATE ON TABLE public.adm_payroll_status_ref TO aide_side;
REVOKE ALL ON TABLE public.adm_payrolls FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_payrolls TO anon;
GRANT DELETE ON TABLE public.adm_payrolls TO authenticated;
GRANT DELETE ON TABLE public.adm_payrolls TO service_role;
GRANT DELETE ON TABLE public.adm_payrolls TO user_side;
GRANT DELETE ON TABLE public.adm_payrolls TO admin_side;
GRANT DELETE ON TABLE public.adm_payrolls TO aide_side;
GRANT INSERT ON TABLE public.adm_payrolls TO anon;
GRANT INSERT ON TABLE public.adm_payrolls TO authenticated;
GRANT INSERT ON TABLE public.adm_payrolls TO service_role;
GRANT INSERT ON TABLE public.adm_payrolls TO user_side;
GRANT INSERT ON TABLE public.adm_payrolls TO admin_side;
GRANT INSERT ON TABLE public.adm_payrolls TO aide_side;
GRANT REFERENCES ON TABLE public.adm_payrolls TO anon;
GRANT REFERENCES ON TABLE public.adm_payrolls TO authenticated;
GRANT REFERENCES ON TABLE public.adm_payrolls TO service_role;
GRANT SELECT ON TABLE public.adm_payrolls TO anon;
GRANT SELECT ON TABLE public.adm_payrolls TO authenticated;
GRANT SELECT ON TABLE public.adm_payrolls TO service_role;
GRANT SELECT ON TABLE public.adm_payrolls TO user_side;
GRANT SELECT ON TABLE public.adm_payrolls TO admin_side;
GRANT SELECT ON TABLE public.adm_payrolls TO aide_side;
GRANT TRIGGER ON TABLE public.adm_payrolls TO anon;
GRANT TRIGGER ON TABLE public.adm_payrolls TO authenticated;
GRANT TRIGGER ON TABLE public.adm_payrolls TO service_role;
GRANT TRUNCATE ON TABLE public.adm_payrolls TO anon;
GRANT TRUNCATE ON TABLE public.adm_payrolls TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_payrolls TO service_role;
GRANT UPDATE ON TABLE public.adm_payrolls TO anon;
GRANT UPDATE ON TABLE public.adm_payrolls TO authenticated;
GRANT UPDATE ON TABLE public.adm_payrolls TO service_role;
GRANT UPDATE ON TABLE public.adm_payrolls TO user_side;
GRANT UPDATE ON TABLE public.adm_payrolls TO admin_side;
GRANT UPDATE ON TABLE public.adm_payrolls TO aide_side;
REVOKE ALL ON TABLE public.adm_refund_status_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO anon;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO service_role;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO user_side;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO admin_side;
GRANT DELETE ON TABLE public.adm_refund_status_ref TO aide_side;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO anon;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO service_role;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO user_side;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO admin_side;
GRANT INSERT ON TABLE public.adm_refund_status_ref TO aide_side;
GRANT REFERENCES ON TABLE public.adm_refund_status_ref TO anon;
GRANT REFERENCES ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT REFERENCES ON TABLE public.adm_refund_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO anon;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO user_side;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO admin_side;
GRANT SELECT ON TABLE public.adm_refund_status_ref TO aide_side;
GRANT TRIGGER ON TABLE public.adm_refund_status_ref TO anon;
GRANT TRIGGER ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT TRIGGER ON TABLE public.adm_refund_status_ref TO service_role;
GRANT TRUNCATE ON TABLE public.adm_refund_status_ref TO anon;
GRANT TRUNCATE ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_refund_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO anon;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO authenticated;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO user_side;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO admin_side;
GRANT UPDATE ON TABLE public.adm_refund_status_ref TO aide_side;
REVOKE ALL ON TABLE public.adm_refunds FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_refunds TO anon;
GRANT DELETE ON TABLE public.adm_refunds TO authenticated;
GRANT DELETE ON TABLE public.adm_refunds TO service_role;
GRANT DELETE ON TABLE public.adm_refunds TO user_side;
GRANT DELETE ON TABLE public.adm_refunds TO admin_side;
GRANT DELETE ON TABLE public.adm_refunds TO aide_side;
GRANT INSERT ON TABLE public.adm_refunds TO anon;
GRANT INSERT ON TABLE public.adm_refunds TO authenticated;
GRANT INSERT ON TABLE public.adm_refunds TO service_role;
GRANT INSERT ON TABLE public.adm_refunds TO user_side;
GRANT INSERT ON TABLE public.adm_refunds TO admin_side;
GRANT INSERT ON TABLE public.adm_refunds TO aide_side;
GRANT REFERENCES ON TABLE public.adm_refunds TO anon;
GRANT REFERENCES ON TABLE public.adm_refunds TO authenticated;
GRANT REFERENCES ON TABLE public.adm_refunds TO service_role;
GRANT SELECT ON TABLE public.adm_refunds TO anon;
GRANT SELECT ON TABLE public.adm_refunds TO authenticated;
GRANT SELECT ON TABLE public.adm_refunds TO service_role;
GRANT SELECT ON TABLE public.adm_refunds TO user_side;
GRANT SELECT ON TABLE public.adm_refunds TO admin_side;
GRANT SELECT ON TABLE public.adm_refunds TO aide_side;
GRANT TRIGGER ON TABLE public.adm_refunds TO anon;
GRANT TRIGGER ON TABLE public.adm_refunds TO authenticated;
GRANT TRIGGER ON TABLE public.adm_refunds TO service_role;
GRANT TRUNCATE ON TABLE public.adm_refunds TO anon;
GRANT TRUNCATE ON TABLE public.adm_refunds TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_refunds TO service_role;
GRANT UPDATE ON TABLE public.adm_refunds TO anon;
GRANT UPDATE ON TABLE public.adm_refunds TO authenticated;
GRANT UPDATE ON TABLE public.adm_refunds TO service_role;
GRANT UPDATE ON TABLE public.adm_refunds TO user_side;
GRANT UPDATE ON TABLE public.adm_refunds TO admin_side;
GRANT UPDATE ON TABLE public.adm_refunds TO aide_side;
REVOKE ALL ON TABLE public.adm_ticket_category_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO anon;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO user_side;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO admin_side;
GRANT DELETE ON TABLE public.adm_ticket_category_ref TO aide_side;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO anon;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO user_side;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO admin_side;
GRANT INSERT ON TABLE public.adm_ticket_category_ref TO aide_side;
GRANT REFERENCES ON TABLE public.adm_ticket_category_ref TO anon;
GRANT REFERENCES ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT REFERENCES ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO anon;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO user_side;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO admin_side;
GRANT SELECT ON TABLE public.adm_ticket_category_ref TO aide_side;
GRANT TRIGGER ON TABLE public.adm_ticket_category_ref TO anon;
GRANT TRIGGER ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT TRIGGER ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT TRUNCATE ON TABLE public.adm_ticket_category_ref TO anon;
GRANT TRUNCATE ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO anon;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO authenticated;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO user_side;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO admin_side;
GRANT UPDATE ON TABLE public.adm_ticket_category_ref TO aide_side;
REVOKE ALL ON TABLE public.adm_ticket_notes FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_ticket_notes TO anon;
GRANT DELETE ON TABLE public.adm_ticket_notes TO authenticated;
GRANT DELETE ON TABLE public.adm_ticket_notes TO service_role;
GRANT DELETE ON TABLE public.adm_ticket_notes TO user_side;
GRANT DELETE ON TABLE public.adm_ticket_notes TO admin_side;
GRANT DELETE ON TABLE public.adm_ticket_notes TO aide_side;
GRANT INSERT ON TABLE public.adm_ticket_notes TO anon;
GRANT INSERT ON TABLE public.adm_ticket_notes TO authenticated;
GRANT INSERT ON TABLE public.adm_ticket_notes TO service_role;
GRANT INSERT ON TABLE public.adm_ticket_notes TO user_side;
GRANT INSERT ON TABLE public.adm_ticket_notes TO admin_side;
GRANT INSERT ON TABLE public.adm_ticket_notes TO aide_side;
GRANT REFERENCES ON TABLE public.adm_ticket_notes TO anon;
GRANT REFERENCES ON TABLE public.adm_ticket_notes TO authenticated;
GRANT REFERENCES ON TABLE public.adm_ticket_notes TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_notes TO anon;
GRANT SELECT ON TABLE public.adm_ticket_notes TO authenticated;
GRANT SELECT ON TABLE public.adm_ticket_notes TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_notes TO user_side;
GRANT SELECT ON TABLE public.adm_ticket_notes TO admin_side;
GRANT SELECT ON TABLE public.adm_ticket_notes TO aide_side;
GRANT TRIGGER ON TABLE public.adm_ticket_notes TO anon;
GRANT TRIGGER ON TABLE public.adm_ticket_notes TO authenticated;
GRANT TRIGGER ON TABLE public.adm_ticket_notes TO service_role;
GRANT TRUNCATE ON TABLE public.adm_ticket_notes TO anon;
GRANT TRUNCATE ON TABLE public.adm_ticket_notes TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_ticket_notes TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO anon;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO authenticated;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO user_side;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO admin_side;
GRANT UPDATE ON TABLE public.adm_ticket_notes TO aide_side;
REVOKE ALL ON TABLE public.adm_ticket_status_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO anon;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO user_side;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO admin_side;
GRANT DELETE ON TABLE public.adm_ticket_status_ref TO aide_side;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO anon;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO user_side;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO admin_side;
GRANT INSERT ON TABLE public.adm_ticket_status_ref TO aide_side;
GRANT REFERENCES ON TABLE public.adm_ticket_status_ref TO anon;
GRANT REFERENCES ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT REFERENCES ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO anon;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO user_side;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO admin_side;
GRANT SELECT ON TABLE public.adm_ticket_status_ref TO aide_side;
GRANT TRIGGER ON TABLE public.adm_ticket_status_ref TO anon;
GRANT TRIGGER ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT TRIGGER ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT TRUNCATE ON TABLE public.adm_ticket_status_ref TO anon;
GRANT TRUNCATE ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO anon;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO authenticated;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO service_role;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO user_side;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO admin_side;
GRANT UPDATE ON TABLE public.adm_ticket_status_ref TO aide_side;
REVOKE ALL ON TABLE public.adm_tickets FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.adm_tickets TO anon;
GRANT DELETE ON TABLE public.adm_tickets TO authenticated;
GRANT DELETE ON TABLE public.adm_tickets TO service_role;
GRANT DELETE ON TABLE public.adm_tickets TO user_side;
GRANT DELETE ON TABLE public.adm_tickets TO admin_side;
GRANT DELETE ON TABLE public.adm_tickets TO aide_side;
GRANT INSERT ON TABLE public.adm_tickets TO anon;
GRANT INSERT ON TABLE public.adm_tickets TO authenticated;
GRANT INSERT ON TABLE public.adm_tickets TO service_role;
GRANT INSERT ON TABLE public.adm_tickets TO user_side;
GRANT INSERT ON TABLE public.adm_tickets TO admin_side;
GRANT INSERT ON TABLE public.adm_tickets TO aide_side;
GRANT REFERENCES ON TABLE public.adm_tickets TO anon;
GRANT REFERENCES ON TABLE public.adm_tickets TO authenticated;
GRANT REFERENCES ON TABLE public.adm_tickets TO service_role;
GRANT SELECT ON TABLE public.adm_tickets TO anon;
GRANT SELECT ON TABLE public.adm_tickets TO authenticated;
GRANT SELECT ON TABLE public.adm_tickets TO service_role;
GRANT SELECT ON TABLE public.adm_tickets TO user_side;
GRANT SELECT ON TABLE public.adm_tickets TO admin_side;
GRANT SELECT ON TABLE public.adm_tickets TO aide_side;
GRANT TRIGGER ON TABLE public.adm_tickets TO anon;
GRANT TRIGGER ON TABLE public.adm_tickets TO authenticated;
GRANT TRIGGER ON TABLE public.adm_tickets TO service_role;
GRANT TRUNCATE ON TABLE public.adm_tickets TO anon;
GRANT TRUNCATE ON TABLE public.adm_tickets TO authenticated;
GRANT TRUNCATE ON TABLE public.adm_tickets TO service_role;
GRANT UPDATE ON TABLE public.adm_tickets TO anon;
GRANT UPDATE ON TABLE public.adm_tickets TO authenticated;
GRANT UPDATE ON TABLE public.adm_tickets TO service_role;
GRANT UPDATE ON TABLE public.adm_tickets TO user_side;
GRANT UPDATE ON TABLE public.adm_tickets TO admin_side;
GRANT UPDATE ON TABLE public.adm_tickets TO aide_side;
REVOKE ALL ON TABLE public.aide_aides FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_aides TO user_side;
GRANT DELETE ON TABLE public.aide_aides TO aide_side;
GRANT INSERT ON TABLE public.aide_aides TO authenticated;
GRANT INSERT ON TABLE public.aide_aides TO service_role;
GRANT INSERT ON TABLE public.aide_aides TO user_side;
GRANT REFERENCES ON TABLE public.aide_aides TO user_side;
GRANT SELECT ON TABLE public.aide_aides TO authenticated;
GRANT SELECT ON TABLE public.aide_aides TO service_role;
GRANT SELECT ON TABLE public.aide_aides TO user_side;
GRANT SELECT ON TABLE public.aide_aides TO aide_side;
GRANT TRIGGER ON TABLE public.aide_aides TO user_side;
GRANT TRUNCATE ON TABLE public.aide_aides TO user_side;
GRANT UPDATE ON TABLE public.aide_aides TO authenticated;
GRANT UPDATE ON TABLE public.aide_aides TO service_role;
GRANT UPDATE ON TABLE public.aide_aides TO user_side;
REVOKE ALL ON TABLE public.aide_aides_category FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_aides_category TO anon;
GRANT DELETE ON TABLE public.aide_aides_category TO authenticated;
GRANT DELETE ON TABLE public.aide_aides_category TO service_role;
GRANT DELETE ON TABLE public.aide_aides_category TO user_side;
GRANT DELETE ON TABLE public.aide_aides_category TO admin_side;
GRANT DELETE ON TABLE public.aide_aides_category TO aide_side;
GRANT INSERT ON TABLE public.aide_aides_category TO anon;
GRANT INSERT ON TABLE public.aide_aides_category TO authenticated;
GRANT INSERT ON TABLE public.aide_aides_category TO service_role;
GRANT INSERT ON TABLE public.aide_aides_category TO user_side;
GRANT INSERT ON TABLE public.aide_aides_category TO admin_side;
GRANT INSERT ON TABLE public.aide_aides_category TO aide_side;
GRANT REFERENCES ON TABLE public.aide_aides_category TO anon;
GRANT REFERENCES ON TABLE public.aide_aides_category TO authenticated;
GRANT REFERENCES ON TABLE public.aide_aides_category TO service_role;
GRANT SELECT ON TABLE public.aide_aides_category TO anon;
GRANT SELECT ON TABLE public.aide_aides_category TO authenticated;
GRANT SELECT ON TABLE public.aide_aides_category TO service_role;
GRANT SELECT ON TABLE public.aide_aides_category TO user_side;
GRANT SELECT ON TABLE public.aide_aides_category TO admin_side;
GRANT SELECT ON TABLE public.aide_aides_category TO aide_side;
GRANT TRIGGER ON TABLE public.aide_aides_category TO anon;
GRANT TRIGGER ON TABLE public.aide_aides_category TO authenticated;
GRANT TRIGGER ON TABLE public.aide_aides_category TO service_role;
GRANT TRUNCATE ON TABLE public.aide_aides_category TO anon;
GRANT TRUNCATE ON TABLE public.aide_aides_category TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_aides_category TO service_role;
GRANT UPDATE ON TABLE public.aide_aides_category TO anon;
GRANT UPDATE ON TABLE public.aide_aides_category TO authenticated;
GRANT UPDATE ON TABLE public.aide_aides_category TO service_role;
GRANT UPDATE ON TABLE public.aide_aides_category TO user_side;
GRANT UPDATE ON TABLE public.aide_aides_category TO admin_side;
GRANT UPDATE ON TABLE public.aide_aides_category TO aide_side;
REVOKE ALL ON TABLE public.aide_aides_service_categories FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT DELETE ON TABLE public.aide_aides_service_categories TO service_role;
GRANT DELETE ON TABLE public.aide_aides_service_categories TO user_side;
GRANT DELETE ON TABLE public.aide_aides_service_categories TO admin_side;
GRANT DELETE ON TABLE public.aide_aides_service_categories TO aide_side;
GRANT INSERT ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT INSERT ON TABLE public.aide_aides_service_categories TO service_role;
GRANT INSERT ON TABLE public.aide_aides_service_categories TO user_side;
GRANT INSERT ON TABLE public.aide_aides_service_categories TO admin_side;
GRANT INSERT ON TABLE public.aide_aides_service_categories TO aide_side;
GRANT REFERENCES ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT REFERENCES ON TABLE public.aide_aides_service_categories TO service_role;
GRANT SELECT ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT SELECT ON TABLE public.aide_aides_service_categories TO service_role;
GRANT SELECT ON TABLE public.aide_aides_service_categories TO user_side;
GRANT SELECT ON TABLE public.aide_aides_service_categories TO admin_side;
GRANT SELECT ON TABLE public.aide_aides_service_categories TO aide_side;
GRANT TRIGGER ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT TRIGGER ON TABLE public.aide_aides_service_categories TO service_role;
GRANT TRUNCATE ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_aides_service_categories TO service_role;
GRANT UPDATE ON TABLE public.aide_aides_service_categories TO authenticated;
GRANT UPDATE ON TABLE public.aide_aides_service_categories TO service_role;
GRANT UPDATE ON TABLE public.aide_aides_service_categories TO user_side;
GRANT UPDATE ON TABLE public.aide_aides_service_categories TO admin_side;
GRANT UPDATE ON TABLE public.aide_aides_service_categories TO aide_side;
REVOKE ALL ON TABLE public.aide_booking_attachments FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_booking_attachments TO anon;
GRANT DELETE ON TABLE public.aide_booking_attachments TO authenticated;
GRANT DELETE ON TABLE public.aide_booking_attachments TO service_role;
GRANT DELETE ON TABLE public.aide_booking_attachments TO user_side;
GRANT DELETE ON TABLE public.aide_booking_attachments TO admin_side;
GRANT DELETE ON TABLE public.aide_booking_attachments TO aide_side;
GRANT INSERT ON TABLE public.aide_booking_attachments TO anon;
GRANT INSERT ON TABLE public.aide_booking_attachments TO authenticated;
GRANT INSERT ON TABLE public.aide_booking_attachments TO service_role;
GRANT INSERT ON TABLE public.aide_booking_attachments TO user_side;
GRANT INSERT ON TABLE public.aide_booking_attachments TO admin_side;
GRANT INSERT ON TABLE public.aide_booking_attachments TO aide_side;
GRANT REFERENCES ON TABLE public.aide_booking_attachments TO anon;
GRANT REFERENCES ON TABLE public.aide_booking_attachments TO authenticated;
GRANT REFERENCES ON TABLE public.aide_booking_attachments TO service_role;
GRANT SELECT ON TABLE public.aide_booking_attachments TO anon;
GRANT SELECT ON TABLE public.aide_booking_attachments TO authenticated;
GRANT SELECT ON TABLE public.aide_booking_attachments TO service_role;
GRANT SELECT ON TABLE public.aide_booking_attachments TO user_side;
GRANT SELECT ON TABLE public.aide_booking_attachments TO admin_side;
GRANT SELECT ON TABLE public.aide_booking_attachments TO aide_side;
GRANT TRIGGER ON TABLE public.aide_booking_attachments TO anon;
GRANT TRIGGER ON TABLE public.aide_booking_attachments TO authenticated;
GRANT TRIGGER ON TABLE public.aide_booking_attachments TO service_role;
GRANT TRUNCATE ON TABLE public.aide_booking_attachments TO anon;
GRANT TRUNCATE ON TABLE public.aide_booking_attachments TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_booking_attachments TO service_role;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO anon;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO authenticated;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO service_role;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO user_side;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO admin_side;
GRANT UPDATE ON TABLE public.aide_booking_attachments TO aide_side;
REVOKE ALL ON TABLE public.aide_condo_distances FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_condo_distances TO anon;
GRANT DELETE ON TABLE public.aide_condo_distances TO authenticated;
GRANT DELETE ON TABLE public.aide_condo_distances TO service_role;
GRANT DELETE ON TABLE public.aide_condo_distances TO user_side;
GRANT DELETE ON TABLE public.aide_condo_distances TO admin_side;
GRANT DELETE ON TABLE public.aide_condo_distances TO aide_side;
GRANT INSERT ON TABLE public.aide_condo_distances TO anon;
GRANT INSERT ON TABLE public.aide_condo_distances TO authenticated;
GRANT INSERT ON TABLE public.aide_condo_distances TO service_role;
GRANT INSERT ON TABLE public.aide_condo_distances TO user_side;
GRANT INSERT ON TABLE public.aide_condo_distances TO admin_side;
GRANT INSERT ON TABLE public.aide_condo_distances TO aide_side;
GRANT REFERENCES ON TABLE public.aide_condo_distances TO anon;
GRANT REFERENCES ON TABLE public.aide_condo_distances TO authenticated;
GRANT REFERENCES ON TABLE public.aide_condo_distances TO service_role;
GRANT SELECT ON TABLE public.aide_condo_distances TO anon;
GRANT SELECT ON TABLE public.aide_condo_distances TO authenticated;
GRANT SELECT ON TABLE public.aide_condo_distances TO service_role;
GRANT SELECT ON TABLE public.aide_condo_distances TO user_side;
GRANT SELECT ON TABLE public.aide_condo_distances TO admin_side;
GRANT SELECT ON TABLE public.aide_condo_distances TO aide_side;
GRANT TRIGGER ON TABLE public.aide_condo_distances TO anon;
GRANT TRIGGER ON TABLE public.aide_condo_distances TO authenticated;
GRANT TRIGGER ON TABLE public.aide_condo_distances TO service_role;
GRANT TRUNCATE ON TABLE public.aide_condo_distances TO anon;
GRANT TRUNCATE ON TABLE public.aide_condo_distances TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_condo_distances TO service_role;
GRANT UPDATE ON TABLE public.aide_condo_distances TO anon;
GRANT UPDATE ON TABLE public.aide_condo_distances TO authenticated;
GRANT UPDATE ON TABLE public.aide_condo_distances TO service_role;
GRANT UPDATE ON TABLE public.aide_condo_distances TO user_side;
GRANT UPDATE ON TABLE public.aide_condo_distances TO admin_side;
GRANT UPDATE ON TABLE public.aide_condo_distances TO aide_side;
REVOKE ALL ON TABLE public.aide_condominium_accreditations FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO anon;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO user_side;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO admin_side;
GRANT DELETE ON TABLE public.aide_condominium_accreditations TO aide_side;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO anon;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO user_side;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO admin_side;
GRANT INSERT ON TABLE public.aide_condominium_accreditations TO aide_side;
GRANT REFERENCES ON TABLE public.aide_condominium_accreditations TO anon;
GRANT REFERENCES ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT REFERENCES ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO anon;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO user_side;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO admin_side;
GRANT SELECT ON TABLE public.aide_condominium_accreditations TO aide_side;
GRANT TRIGGER ON TABLE public.aide_condominium_accreditations TO anon;
GRANT TRIGGER ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT TRIGGER ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT TRUNCATE ON TABLE public.aide_condominium_accreditations TO anon;
GRANT TRUNCATE ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO anon;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO authenticated;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO service_role;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO user_side;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO admin_side;
GRANT UPDATE ON TABLE public.aide_condominium_accreditations TO aide_side;
REVOKE ALL ON TABLE public.aide_locations FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_locations TO authenticated;
GRANT DELETE ON TABLE public.aide_locations TO service_role;
GRANT DELETE ON TABLE public.aide_locations TO user_side;
GRANT DELETE ON TABLE public.aide_locations TO admin_side;
GRANT DELETE ON TABLE public.aide_locations TO aide_side;
GRANT INSERT ON TABLE public.aide_locations TO authenticated;
GRANT INSERT ON TABLE public.aide_locations TO service_role;
GRANT INSERT ON TABLE public.aide_locations TO user_side;
GRANT INSERT ON TABLE public.aide_locations TO admin_side;
GRANT INSERT ON TABLE public.aide_locations TO aide_side;
GRANT REFERENCES ON TABLE public.aide_locations TO authenticated;
GRANT REFERENCES ON TABLE public.aide_locations TO service_role;
GRANT SELECT ON TABLE public.aide_locations TO authenticated;
GRANT SELECT ON TABLE public.aide_locations TO service_role;
GRANT SELECT ON TABLE public.aide_locations TO user_side;
GRANT SELECT ON TABLE public.aide_locations TO admin_side;
GRANT SELECT ON TABLE public.aide_locations TO aide_side;
GRANT TRIGGER ON TABLE public.aide_locations TO authenticated;
GRANT TRIGGER ON TABLE public.aide_locations TO service_role;
GRANT TRUNCATE ON TABLE public.aide_locations TO authenticated;
GRANT TRUNCATE ON TABLE public.aide_locations TO service_role;
GRANT UPDATE ON TABLE public.aide_locations TO authenticated;
GRANT UPDATE ON TABLE public.aide_locations TO service_role;
GRANT UPDATE ON TABLE public.aide_locations TO user_side;
GRANT UPDATE ON TABLE public.aide_locations TO admin_side;
GRANT UPDATE ON TABLE public.aide_locations TO aide_side;
REVOKE ALL ON TABLE public.aide_service_categories FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.aide_service_categories TO user_side;
GRANT INSERT ON TABLE public.aide_service_categories TO user_side;
GRANT REFERENCES ON TABLE public.aide_service_categories TO user_side;
GRANT SELECT ON TABLE public.aide_service_categories TO authenticated;
GRANT SELECT ON TABLE public.aide_service_categories TO user_side;
GRANT TRIGGER ON TABLE public.aide_service_categories TO user_side;
GRANT TRUNCATE ON TABLE public.aide_service_categories TO user_side;
GRANT UPDATE ON TABLE public.aide_service_categories TO user_side;
REVOKE ALL ON TABLE public.aide_service_prices FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
REVOKE ALL ON TABLE public.daily_code_counters FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.daily_code_counters TO anon;
GRANT DELETE ON TABLE public.daily_code_counters TO authenticated;
GRANT DELETE ON TABLE public.daily_code_counters TO service_role;
GRANT DELETE ON TABLE public.daily_code_counters TO user_side;
GRANT DELETE ON TABLE public.daily_code_counters TO admin_side;
GRANT DELETE ON TABLE public.daily_code_counters TO aide_side;
GRANT INSERT ON TABLE public.daily_code_counters TO anon;
GRANT INSERT ON TABLE public.daily_code_counters TO authenticated;
GRANT INSERT ON TABLE public.daily_code_counters TO service_role;
GRANT INSERT ON TABLE public.daily_code_counters TO user_side;
GRANT INSERT ON TABLE public.daily_code_counters TO admin_side;
GRANT INSERT ON TABLE public.daily_code_counters TO aide_side;
GRANT REFERENCES ON TABLE public.daily_code_counters TO anon;
GRANT REFERENCES ON TABLE public.daily_code_counters TO authenticated;
GRANT REFERENCES ON TABLE public.daily_code_counters TO service_role;
GRANT SELECT ON TABLE public.daily_code_counters TO anon;
GRANT SELECT ON TABLE public.daily_code_counters TO authenticated;
GRANT SELECT ON TABLE public.daily_code_counters TO service_role;
GRANT SELECT ON TABLE public.daily_code_counters TO user_side;
GRANT SELECT ON TABLE public.daily_code_counters TO admin_side;
GRANT SELECT ON TABLE public.daily_code_counters TO aide_side;
GRANT TRIGGER ON TABLE public.daily_code_counters TO anon;
GRANT TRIGGER ON TABLE public.daily_code_counters TO authenticated;
GRANT TRIGGER ON TABLE public.daily_code_counters TO service_role;
GRANT TRUNCATE ON TABLE public.daily_code_counters TO anon;
GRANT TRUNCATE ON TABLE public.daily_code_counters TO authenticated;
GRANT TRUNCATE ON TABLE public.daily_code_counters TO service_role;
GRANT UPDATE ON TABLE public.daily_code_counters TO anon;
GRANT UPDATE ON TABLE public.daily_code_counters TO authenticated;
GRANT UPDATE ON TABLE public.daily_code_counters TO service_role;
GRANT UPDATE ON TABLE public.daily_code_counters TO user_side;
GRANT UPDATE ON TABLE public.daily_code_counters TO admin_side;
GRANT UPDATE ON TABLE public.daily_code_counters TO aide_side;
REVOKE ALL ON TABLE public.usr_booking_charges FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_booking_charges TO user_side;
GRANT INSERT ON TABLE public.usr_booking_charges TO user_side;
GRANT REFERENCES ON TABLE public.usr_booking_charges TO user_side;
GRANT SELECT ON TABLE public.usr_booking_charges TO authenticated;
GRANT SELECT ON TABLE public.usr_booking_charges TO user_side;
GRANT TRIGGER ON TABLE public.usr_booking_charges TO user_side;
GRANT TRUNCATE ON TABLE public.usr_booking_charges TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_charges TO user_side;
REVOKE ALL ON TABLE public.usr_booking_messages FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_booking_messages TO user_side;
GRANT INSERT ON TABLE public.usr_booking_messages TO authenticated;
GRANT INSERT ON TABLE public.usr_booking_messages TO user_side;
GRANT REFERENCES ON TABLE public.usr_booking_messages TO user_side;
GRANT SELECT ON TABLE public.usr_booking_messages TO authenticated;
GRANT SELECT ON TABLE public.usr_booking_messages TO user_side;
GRANT TRIGGER ON TABLE public.usr_booking_messages TO user_side;
GRANT TRUNCATE ON TABLE public.usr_booking_messages TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_messages TO user_side;
REVOKE ALL ON TABLE public.usr_booking_offers FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_booking_offers TO user_side;
GRANT DELETE ON TABLE public.usr_booking_offers TO aide_side;
GRANT INSERT ON TABLE public.usr_booking_offers TO anon;
GRANT INSERT ON TABLE public.usr_booking_offers TO authenticated;
GRANT INSERT ON TABLE public.usr_booking_offers TO service_role;
GRANT INSERT ON TABLE public.usr_booking_offers TO user_side;
GRANT INSERT ON TABLE public.usr_booking_offers TO aide_side;
GRANT REFERENCES ON TABLE public.usr_booking_offers TO user_side;
GRANT SELECT ON TABLE public.usr_booking_offers TO anon;
GRANT SELECT ON TABLE public.usr_booking_offers TO authenticated;
GRANT SELECT ON TABLE public.usr_booking_offers TO service_role;
GRANT SELECT ON TABLE public.usr_booking_offers TO user_side;
GRANT SELECT ON TABLE public.usr_booking_offers TO aide_side;
GRANT TRIGGER ON TABLE public.usr_booking_offers TO user_side;
GRANT TRUNCATE ON TABLE public.usr_booking_offers TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_offers TO anon;
GRANT UPDATE ON TABLE public.usr_booking_offers TO authenticated;
GRANT UPDATE ON TABLE public.usr_booking_offers TO service_role;
GRANT UPDATE ON TABLE public.usr_booking_offers TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_offers TO aide_side;
REVOKE ALL ON TABLE public.usr_booking_reviews FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_booking_reviews TO user_side;
GRANT INSERT ON TABLE public.usr_booking_reviews TO user_side;
GRANT REFERENCES ON TABLE public.usr_booking_reviews TO user_side;
GRANT SELECT ON TABLE public.usr_booking_reviews TO user_side;
GRANT TRIGGER ON TABLE public.usr_booking_reviews TO user_side;
GRANT TRUNCATE ON TABLE public.usr_booking_reviews TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_reviews TO user_side;
REVOKE ALL ON TABLE public.usr_booking_status_history FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_booking_status_history TO user_side;
GRANT DELETE ON TABLE public.usr_booking_status_history TO aide_side;
GRANT INSERT ON TABLE public.usr_booking_status_history TO user_side;
GRANT INSERT ON TABLE public.usr_booking_status_history TO aide_side;
GRANT REFERENCES ON TABLE public.usr_booking_status_history TO user_side;
GRANT SELECT ON TABLE public.usr_booking_status_history TO user_side;
GRANT SELECT ON TABLE public.usr_booking_status_history TO aide_side;
GRANT TRIGGER ON TABLE public.usr_booking_status_history TO user_side;
GRANT TRUNCATE ON TABLE public.usr_booking_status_history TO user_side;
GRANT UPDATE ON TABLE public.usr_booking_status_history TO user_side;
REVOKE ALL ON TABLE public.usr_bookings FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_bookings TO anon;
GRANT DELETE ON TABLE public.usr_bookings TO authenticated;
GRANT DELETE ON TABLE public.usr_bookings TO service_role;
GRANT DELETE ON TABLE public.usr_bookings TO user_side;
GRANT DELETE ON TABLE public.usr_bookings TO admin_side;
GRANT DELETE ON TABLE public.usr_bookings TO aide_side;
GRANT INSERT ON TABLE public.usr_bookings TO anon;
GRANT INSERT ON TABLE public.usr_bookings TO authenticated;
GRANT INSERT ON TABLE public.usr_bookings TO service_role;
GRANT INSERT ON TABLE public.usr_bookings TO user_side;
GRANT INSERT ON TABLE public.usr_bookings TO admin_side;
GRANT INSERT ON TABLE public.usr_bookings TO aide_side;
GRANT REFERENCES ON TABLE public.usr_bookings TO anon;
GRANT REFERENCES ON TABLE public.usr_bookings TO authenticated;
GRANT REFERENCES ON TABLE public.usr_bookings TO service_role;
GRANT REFERENCES ON TABLE public.usr_bookings TO user_side;
GRANT SELECT ON TABLE public.usr_bookings TO anon;
GRANT SELECT ON TABLE public.usr_bookings TO authenticated;
GRANT SELECT ON TABLE public.usr_bookings TO service_role;
GRANT SELECT ON TABLE public.usr_bookings TO user_side;
GRANT SELECT ON TABLE public.usr_bookings TO admin_side;
GRANT SELECT ON TABLE public.usr_bookings TO aide_side;
GRANT TRIGGER ON TABLE public.usr_bookings TO anon;
GRANT TRIGGER ON TABLE public.usr_bookings TO authenticated;
GRANT TRIGGER ON TABLE public.usr_bookings TO service_role;
GRANT TRIGGER ON TABLE public.usr_bookings TO user_side;
GRANT TRUNCATE ON TABLE public.usr_bookings TO anon;
GRANT TRUNCATE ON TABLE public.usr_bookings TO authenticated;
GRANT TRUNCATE ON TABLE public.usr_bookings TO service_role;
GRANT TRUNCATE ON TABLE public.usr_bookings TO user_side;
GRANT UPDATE ON TABLE public.usr_bookings TO anon;
GRANT UPDATE ON TABLE public.usr_bookings TO authenticated;
GRANT UPDATE ON TABLE public.usr_bookings TO service_role;
GRANT UPDATE ON TABLE public.usr_bookings TO user_side;
GRANT UPDATE ON TABLE public.usr_bookings TO admin_side;
GRANT UPDATE ON TABLE public.usr_bookings TO aide_side;
REVOKE ALL ON TABLE public.usr_bookings_v FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_bookings_v TO user_side;
GRANT INSERT ON TABLE public.usr_bookings_v TO user_side;
GRANT REFERENCES ON TABLE public.usr_bookings_v TO user_side;
GRANT SELECT ON TABLE public.usr_bookings_v TO anon;
GRANT SELECT ON TABLE public.usr_bookings_v TO authenticated;
GRANT SELECT ON TABLE public.usr_bookings_v TO service_role;
GRANT SELECT ON TABLE public.usr_bookings_v TO user_side;
GRANT SELECT ON TABLE public.usr_bookings_v TO aide_side;
GRANT TRIGGER ON TABLE public.usr_bookings_v TO user_side;
GRANT TRUNCATE ON TABLE public.usr_bookings_v TO user_side;
GRANT UPDATE ON TABLE public.usr_bookings_v TO user_side;
REVOKE ALL ON TABLE public.usr_condominiums FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_condominiums TO user_side;
GRANT INSERT ON TABLE public.usr_condominiums TO user_side;
GRANT REFERENCES ON TABLE public.usr_condominiums TO user_side;
GRANT SELECT ON TABLE public.usr_condominiums TO authenticated;
GRANT SELECT ON TABLE public.usr_condominiums TO user_side;
GRANT SELECT ON TABLE public.usr_condominiums TO aide_side;
GRANT TRIGGER ON TABLE public.usr_condominiums TO user_side;
GRANT TRUNCATE ON TABLE public.usr_condominiums TO user_side;
GRANT UPDATE ON TABLE public.usr_condominiums TO user_side;
REVOKE ALL ON TABLE public.usr_payment_method_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO anon;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO service_role;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO user_side;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO admin_side;
GRANT DELETE ON TABLE public.usr_payment_method_ref TO aide_side;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO anon;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO service_role;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO user_side;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO admin_side;
GRANT INSERT ON TABLE public.usr_payment_method_ref TO aide_side;
GRANT REFERENCES ON TABLE public.usr_payment_method_ref TO anon;
GRANT REFERENCES ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT REFERENCES ON TABLE public.usr_payment_method_ref TO service_role;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO anon;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO service_role;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO user_side;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO admin_side;
GRANT SELECT ON TABLE public.usr_payment_method_ref TO aide_side;
GRANT TRIGGER ON TABLE public.usr_payment_method_ref TO anon;
GRANT TRIGGER ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT TRIGGER ON TABLE public.usr_payment_method_ref TO service_role;
GRANT TRUNCATE ON TABLE public.usr_payment_method_ref TO anon;
GRANT TRUNCATE ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.usr_payment_method_ref TO service_role;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO anon;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO authenticated;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO service_role;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO user_side;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO admin_side;
GRANT UPDATE ON TABLE public.usr_payment_method_ref TO aide_side;
REVOKE ALL ON TABLE public.usr_payment_status_ref FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO anon;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO service_role;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO user_side;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO admin_side;
GRANT DELETE ON TABLE public.usr_payment_status_ref TO aide_side;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO anon;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO service_role;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO user_side;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO admin_side;
GRANT INSERT ON TABLE public.usr_payment_status_ref TO aide_side;
GRANT REFERENCES ON TABLE public.usr_payment_status_ref TO anon;
GRANT REFERENCES ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT REFERENCES ON TABLE public.usr_payment_status_ref TO service_role;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO anon;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO service_role;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO user_side;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO admin_side;
GRANT SELECT ON TABLE public.usr_payment_status_ref TO aide_side;
GRANT TRIGGER ON TABLE public.usr_payment_status_ref TO anon;
GRANT TRIGGER ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT TRIGGER ON TABLE public.usr_payment_status_ref TO service_role;
GRANT TRUNCATE ON TABLE public.usr_payment_status_ref TO anon;
GRANT TRUNCATE ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT TRUNCATE ON TABLE public.usr_payment_status_ref TO service_role;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO anon;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO authenticated;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO service_role;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO user_side;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO admin_side;
GRANT UPDATE ON TABLE public.usr_payment_status_ref TO aide_side;
REVOKE ALL ON TABLE public.usr_payments FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_payments TO anon;
GRANT DELETE ON TABLE public.usr_payments TO authenticated;
GRANT DELETE ON TABLE public.usr_payments TO service_role;
GRANT DELETE ON TABLE public.usr_payments TO user_side;
GRANT DELETE ON TABLE public.usr_payments TO admin_side;
GRANT DELETE ON TABLE public.usr_payments TO aide_side;
GRANT INSERT ON TABLE public.usr_payments TO anon;
GRANT INSERT ON TABLE public.usr_payments TO authenticated;
GRANT INSERT ON TABLE public.usr_payments TO service_role;
GRANT INSERT ON TABLE public.usr_payments TO user_side;
GRANT INSERT ON TABLE public.usr_payments TO admin_side;
GRANT INSERT ON TABLE public.usr_payments TO aide_side;
GRANT REFERENCES ON TABLE public.usr_payments TO anon;
GRANT REFERENCES ON TABLE public.usr_payments TO authenticated;
GRANT REFERENCES ON TABLE public.usr_payments TO service_role;
GRANT SELECT ON TABLE public.usr_payments TO anon;
GRANT SELECT ON TABLE public.usr_payments TO authenticated;
GRANT SELECT ON TABLE public.usr_payments TO service_role;
GRANT SELECT ON TABLE public.usr_payments TO user_side;
GRANT SELECT ON TABLE public.usr_payments TO admin_side;
GRANT SELECT ON TABLE public.usr_payments TO aide_side;
GRANT TRIGGER ON TABLE public.usr_payments TO anon;
GRANT TRIGGER ON TABLE public.usr_payments TO authenticated;
GRANT TRIGGER ON TABLE public.usr_payments TO service_role;
GRANT TRUNCATE ON TABLE public.usr_payments TO anon;
GRANT TRUNCATE ON TABLE public.usr_payments TO authenticated;
GRANT TRUNCATE ON TABLE public.usr_payments TO service_role;
GRANT UPDATE ON TABLE public.usr_payments TO anon;
GRANT UPDATE ON TABLE public.usr_payments TO authenticated;
GRANT UPDATE ON TABLE public.usr_payments TO service_role;
GRANT UPDATE ON TABLE public.usr_payments TO user_side;
GRANT UPDATE ON TABLE public.usr_payments TO admin_side;
GRANT UPDATE ON TABLE public.usr_payments TO aide_side;
REVOKE ALL ON TABLE public.usr_resident_addresses FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_resident_addresses TO user_side;
GRANT DELETE ON TABLE public.usr_resident_addresses TO aide_side;
GRANT INSERT ON TABLE public.usr_resident_addresses TO user_side;
GRANT INSERT ON TABLE public.usr_resident_addresses TO aide_side;
GRANT REFERENCES ON TABLE public.usr_resident_addresses TO user_side;
GRANT SELECT ON TABLE public.usr_resident_addresses TO authenticated;
GRANT SELECT ON TABLE public.usr_resident_addresses TO user_side;
GRANT SELECT ON TABLE public.usr_resident_addresses TO aide_side;
GRANT TRIGGER ON TABLE public.usr_resident_addresses TO user_side;
GRANT TRUNCATE ON TABLE public.usr_resident_addresses TO user_side;
GRANT UPDATE ON TABLE public.usr_resident_addresses TO user_side;
GRANT UPDATE ON TABLE public.usr_resident_addresses TO aide_side;
REVOKE ALL ON TABLE public.usr_residents FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.usr_residents TO anon;
GRANT DELETE ON TABLE public.usr_residents TO authenticated;
GRANT DELETE ON TABLE public.usr_residents TO service_role;
GRANT DELETE ON TABLE public.usr_residents TO user_side;
GRANT DELETE ON TABLE public.usr_residents TO admin_side;
GRANT DELETE ON TABLE public.usr_residents TO aide_side;
GRANT INSERT ON TABLE public.usr_residents TO anon;
GRANT INSERT ON TABLE public.usr_residents TO authenticated;
GRANT INSERT ON TABLE public.usr_residents TO service_role;
GRANT INSERT ON TABLE public.usr_residents TO user_side;
GRANT INSERT ON TABLE public.usr_residents TO admin_side;
GRANT INSERT ON TABLE public.usr_residents TO aide_side;
GRANT REFERENCES ON TABLE public.usr_residents TO anon;
GRANT REFERENCES ON TABLE public.usr_residents TO authenticated;
GRANT REFERENCES ON TABLE public.usr_residents TO service_role;
GRANT REFERENCES ON TABLE public.usr_residents TO user_side;
GRANT SELECT ON TABLE public.usr_residents TO anon;
GRANT SELECT ON TABLE public.usr_residents TO authenticated;
GRANT SELECT ON TABLE public.usr_residents TO service_role;
GRANT SELECT ON TABLE public.usr_residents TO user_side;
GRANT SELECT ON TABLE public.usr_residents TO admin_side;
GRANT SELECT ON TABLE public.usr_residents TO aide_side;
GRANT TRIGGER ON TABLE public.usr_residents TO anon;
GRANT TRIGGER ON TABLE public.usr_residents TO authenticated;
GRANT TRIGGER ON TABLE public.usr_residents TO service_role;
GRANT TRIGGER ON TABLE public.usr_residents TO user_side;
GRANT TRUNCATE ON TABLE public.usr_residents TO anon;
GRANT TRUNCATE ON TABLE public.usr_residents TO authenticated;
GRANT TRUNCATE ON TABLE public.usr_residents TO service_role;
GRANT TRUNCATE ON TABLE public.usr_residents TO user_side;
GRANT UPDATE ON TABLE public.usr_residents TO anon;
GRANT UPDATE ON TABLE public.usr_residents TO authenticated;
GRANT UPDATE ON TABLE public.usr_residents TO service_role;
GRANT UPDATE ON TABLE public.usr_residents TO user_side;
GRANT UPDATE ON TABLE public.usr_residents TO admin_side;
GRANT UPDATE ON TABLE public.usr_residents TO aide_side;
REVOKE ALL ON TABLE public.var_conname FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT DELETE ON TABLE public.var_conname TO anon;
GRANT DELETE ON TABLE public.var_conname TO authenticated;
GRANT DELETE ON TABLE public.var_conname TO service_role;
GRANT DELETE ON TABLE public.var_conname TO user_side;
GRANT DELETE ON TABLE public.var_conname TO admin_side;
GRANT DELETE ON TABLE public.var_conname TO aide_side;
GRANT INSERT ON TABLE public.var_conname TO anon;
GRANT INSERT ON TABLE public.var_conname TO authenticated;
GRANT INSERT ON TABLE public.var_conname TO service_role;
GRANT INSERT ON TABLE public.var_conname TO user_side;
GRANT INSERT ON TABLE public.var_conname TO admin_side;
GRANT INSERT ON TABLE public.var_conname TO aide_side;
GRANT REFERENCES ON TABLE public.var_conname TO anon;
GRANT REFERENCES ON TABLE public.var_conname TO authenticated;
GRANT REFERENCES ON TABLE public.var_conname TO service_role;
GRANT SELECT ON TABLE public.var_conname TO anon;
GRANT SELECT ON TABLE public.var_conname TO authenticated;
GRANT SELECT ON TABLE public.var_conname TO service_role;
GRANT SELECT ON TABLE public.var_conname TO user_side;
GRANT SELECT ON TABLE public.var_conname TO admin_side;
GRANT SELECT ON TABLE public.var_conname TO aide_side;
GRANT TRIGGER ON TABLE public.var_conname TO anon;
GRANT TRIGGER ON TABLE public.var_conname TO authenticated;
GRANT TRIGGER ON TABLE public.var_conname TO service_role;
GRANT TRUNCATE ON TABLE public.var_conname TO anon;
GRANT TRUNCATE ON TABLE public.var_conname TO authenticated;
GRANT TRUNCATE ON TABLE public.var_conname TO service_role;
GRANT UPDATE ON TABLE public.var_conname TO anon;
GRANT UPDATE ON TABLE public.var_conname TO authenticated;
GRANT UPDATE ON TABLE public.var_conname TO service_role;
GRANT UPDATE ON TABLE public.var_conname TO user_side;
GRANT UPDATE ON TABLE public.var_conname TO admin_side;
GRANT UPDATE ON TABLE public.var_conname TO aide_side;
REVOKE ALL ON FUNCTION adm_create_payroll(date,date,boolean,text) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_create_payroll(date,date,boolean,text) TO anon;
GRANT EXECUTE ON FUNCTION adm_create_payroll(date,date,boolean,text) TO authenticated;
GRANT EXECUTE ON FUNCTION adm_create_payroll(date,date,boolean,text) TO service_role;
REVOKE ALL ON FUNCTION adm_disbursements_ensure_booking(uuid) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_disbursements_ensure_booking(uuid) TO anon;
GRANT EXECUTE ON FUNCTION adm_disbursements_ensure_booking(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION adm_disbursements_ensure_booking(uuid) TO service_role;
REVOKE ALL ON FUNCTION adm_disbursements_sync_payroll_totals() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_disbursements_sync_payroll_totals() TO PUBLIC;
GRANT EXECUTE ON FUNCTION adm_disbursements_sync_payroll_totals() TO anon;
GRANT EXECUTE ON FUNCTION adm_disbursements_sync_payroll_totals() TO authenticated;
GRANT EXECUTE ON FUNCTION adm_disbursements_sync_payroll_totals() TO service_role;
REVOKE ALL ON FUNCTION adm_handle_disbursement() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_handle_disbursement() TO PUBLIC;
GRANT EXECUTE ON FUNCTION adm_handle_disbursement() TO anon;
GRANT EXECUTE ON FUNCTION adm_handle_disbursement() TO authenticated;
GRANT EXECUTE ON FUNCTION adm_handle_disbursement() TO service_role;
REVOKE ALL ON FUNCTION adm_handle_soft_delete() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_handle_soft_delete() TO PUBLIC;
GRANT EXECUTE ON FUNCTION adm_handle_soft_delete() TO anon;
GRANT EXECUTE ON FUNCTION adm_handle_soft_delete() TO authenticated;
GRANT EXECUTE ON FUNCTION adm_handle_soft_delete() TO service_role;
REVOKE ALL ON FUNCTION adm_payrolls_restrict_bad_edits() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_payrolls_restrict_bad_edits() TO PUBLIC;
GRANT EXECUTE ON FUNCTION adm_payrolls_restrict_bad_edits() TO anon;
GRANT EXECUTE ON FUNCTION adm_payrolls_restrict_bad_edits() TO authenticated;
GRANT EXECUTE ON FUNCTION adm_payrolls_restrict_bad_edits() TO service_role;
REVOKE ALL ON FUNCTION adm_recalculate_payroll(uuid) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_recalculate_payroll(uuid) TO anon;
GRANT EXECUTE ON FUNCTION adm_recalculate_payroll(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION adm_recalculate_payroll(uuid) TO service_role;
REVOKE ALL ON FUNCTION adm_soft_delete(text,uuid) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION adm_soft_delete(text,uuid) TO anon;
GRANT EXECUTE ON FUNCTION adm_soft_delete(text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION adm_soft_delete(text,uuid) TO service_role;
REVOKE ALL ON FUNCTION assign_daily_code() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION assign_daily_code() TO PUBLIC;
GRANT EXECUTE ON FUNCTION assign_daily_code() TO anon;
GRANT EXECUTE ON FUNCTION assign_daily_code() TO authenticated;
GRANT EXECUTE ON FUNCTION assign_daily_code() TO service_role;
REVOKE ALL ON FUNCTION check_aide_contact_exists(text,text) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION check_aide_contact_exists(text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION check_aide_contact_exists(text,text) TO anon;
GRANT EXECUTE ON FUNCTION check_aide_contact_exists(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION check_aide_contact_exists(text,text) TO service_role;
REVOKE ALL ON FUNCTION delete_test_aide(text,text) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION delete_test_aide(text,text) TO service_role;
GRANT EXECUTE ON FUNCTION delete_test_aide(text,text) TO aide_side;
REVOKE ALL ON FUNCTION delete_test_auth_user(text,text) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION delete_test_auth_user(text,text) TO service_role;
GRANT EXECUTE ON FUNCTION delete_test_auth_user(text,text) TO aide_side;
REVOKE ALL ON FUNCTION get_employee_login_email(text) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION get_employee_login_email(text) TO anon;
GRANT EXECUTE ON FUNCTION get_employee_login_email(text) TO authenticated;
GRANT EXECUTE ON FUNCTION get_employee_login_email(text) TO service_role;
REVOKE ALL ON FUNCTION has_adm_role(text[]) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION has_adm_role(text[]) TO anon;
GRANT EXECUTE ON FUNCTION has_adm_role(text[]) TO authenticated;
GRANT EXECUTE ON FUNCTION has_adm_role(text[]) TO service_role;
REVOKE ALL ON FUNCTION hook_block_oauth_signup(jsonb) FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION hook_block_oauth_signup(jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION hook_block_oauth_signup(jsonb) TO supabase_auth_admin;
REVOKE ALL ON FUNCTION rls_auto_enable() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO PUBLIC;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO anon;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO authenticated;
GRANT EXECUTE ON FUNCTION rls_auto_enable() TO service_role;
REVOKE ALL ON FUNCTION sync_aide_service_category_names() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION sync_aide_service_category_names() TO PUBLIC;
GRANT EXECUTE ON FUNCTION sync_aide_service_category_names() TO anon;
GRANT EXECUTE ON FUNCTION sync_aide_service_category_names() TO authenticated;
GRANT EXECUTE ON FUNCTION sync_aide_service_category_names() TO service_role;
REVOKE ALL ON FUNCTION usr_bookings_auto_disbursement() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION usr_bookings_auto_disbursement() TO PUBLIC;
GRANT EXECUTE ON FUNCTION usr_bookings_auto_disbursement() TO anon;
GRANT EXECUTE ON FUNCTION usr_bookings_auto_disbursement() TO authenticated;
GRANT EXECUTE ON FUNCTION usr_bookings_auto_disbursement() TO service_role;
REVOKE ALL ON FUNCTION usr_log_booking_status() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION usr_log_booking_status() TO PUBLIC;
REVOKE ALL ON FUNCTION usr_payments_auto_disbursement() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION usr_payments_auto_disbursement() TO PUBLIC;
GRANT EXECUTE ON FUNCTION usr_payments_auto_disbursement() TO anon;
GRANT EXECUTE ON FUNCTION usr_payments_auto_disbursement() TO authenticated;
GRANT EXECUTE ON FUNCTION usr_payments_auto_disbursement() TO service_role;
REVOKE ALL ON FUNCTION usr_payments_handle_change() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION usr_payments_handle_change() TO PUBLIC;
GRANT EXECUTE ON FUNCTION usr_payments_handle_change() TO anon;
GRANT EXECUTE ON FUNCTION usr_payments_handle_change() TO authenticated;
GRANT EXECUTE ON FUNCTION usr_payments_handle_change() TO service_role;
REVOKE ALL ON FUNCTION usr_touch_updated_at() FROM PUBLIC, anon, authenticated, service_role, user_side, admin_side, aide_side;
GRANT EXECUTE ON FUNCTION usr_touch_updated_at() TO PUBLIC;
ALTER TABLE public.aide_aides OWNER TO user_side;
ALTER TABLE public.aide_service_categories OWNER TO user_side;
ALTER TABLE public.aide_service_prices OWNER TO user_side;
ALTER TABLE public.usr_booking_charges OWNER TO user_side;
ALTER TABLE public.usr_booking_messages OWNER TO user_side;
ALTER TABLE public.usr_booking_offers OWNER TO user_side;
ALTER TABLE public.usr_booking_reviews OWNER TO user_side;
ALTER TABLE public.usr_booking_status_history OWNER TO user_side;
ALTER TABLE public.usr_bookings OWNER TO user_side;
ALTER TABLE public.usr_bookings_v OWNER TO user_side;
ALTER TABLE public.usr_condominiums OWNER TO user_side;
ALTER TABLE public.usr_resident_addresses OWNER TO user_side;
ALTER TABLE public.usr_residents OWNER TO user_side;
ALTER FUNCTION usr_log_booking_status() OWNER TO user_side;
ALTER FUNCTION usr_touch_updated_at() OWNER TO user_side;  
COMMIT;
