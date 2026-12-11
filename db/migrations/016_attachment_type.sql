-- Migration 016: MAIN and the test project. Team 2 added attachment_type to aide_booking_attachments
-- (agreed 2026-12-11): 'booking_photo' is a resident's request photo, 'part' and 'receipt' are the
-- Manong's billing photos. The app now writes 'booking_photo' and reads only those rows.
--   On main the column and check already exist, so this only types the older request photos.
--   On the test project it adds them first. Safe to run twice.
ALTER TABLE public.aide_booking_attachments ADD COLUMN IF NOT EXISTS attachment_type text;
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.aide_booking_attachments'::regclass
                 AND contype = 'c' AND pg_get_constraintdef(oid) LIKE '%attachment_type%') THEN
    ALTER TABLE public.aide_booking_attachments ADD CONSTRAINT aide_booking_attachments_attachment_type_check
      CHECK (attachment_type = ANY (ARRAY['booking_photo', 'part', 'receipt']));
  END IF;
END $$;
-- Request photos are saved under <booking>/request/ (app.js), so the path tells them apart.
UPDATE public.aide_booking_attachments SET attachment_type = 'booking_photo'
  WHERE attachment_type IS NULL AND file_url LIKE '%/request/%';
