-- Migration: fix upload validation trigger (size null at BEFORE INSERT)
-- Date: 2026-12-01

-- 1) Relax trigger: only reject when size is known and exceeds limit
CREATE OR REPLACE FUNCTION public.validate_bukti_upload()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, storage
AS $$
DECLARE
  v_size BIGINT;
  v_mime TEXT;
  v_name TEXT;
BEGIN
  IF NEW.bucket_id IS DISTINCT FROM 'bukti-aspirasi' THEN
    RETURN NEW;
  END IF;

  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Harus login untuk mengunggah foto';
  END IF;

  -- size may be null during BEFORE INSERT; rely on native bucket limit otherwise
  BEGIN
    v_size := (NEW.metadata->>'size')::BIGINT;
  EXCEPTION WHEN OTHERS THEN
    v_size := NULL;
  END;
  IF v_size IS NOT NULL AND v_size > 0 AND v_size > 5 * 1024 * 1024 THEN
    RAISE EXCEPTION 'Ukuran foto maksimal 5MB';
  END IF;

  v_mime := COALESCE(NEW.metadata->>'mimetype', '');
  IF v_mime <> '' AND v_mime NOT IN ('image/jpeg', 'image/jpg', 'image/png', 'image/webp') THEN
    RAISE EXCEPTION 'Format foto harus JPG, PNG, atau WebP';
  END IF;

  v_name := NEW.name;
  IF v_name !~ '^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+\.(jpg|jpeg|png|webp)$' THEN
    RAISE EXCEPTION 'Nama file bukti tidak valid';
  END IF;

  RETURN NEW;
END;
$$;

-- 2) Native bucket enforcement (storage-api checks from request)
UPDATE storage.buckets
SET file_size_limit = 5 * 1024 * 1024,
    allowed_mime_types = ARRAY['image/jpeg','image/jpg','image/png','image/webp']
WHERE id = 'bukti-aspirasi';

GRANT EXECUTE ON FUNCTION public.validate_bukti_upload() TO authenticated;
REVOKE EXECUTE ON FUNCTION public.validate_bukti_upload() FROM anon;
