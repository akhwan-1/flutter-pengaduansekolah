-- Migration: server-side upload validation + audit monitoring
-- Date: 2026-11-25
-- Menutup sisa risiko #2 (validasi file hanya di client) dan
-- #4 (audit log belum dipantau) dari docs/security_audit.md.

-- ============================================================
-- 1) Validasi upload bukti di sisi server (trigger storage)
-- ============================================================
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

  -- wajib login (policy sudah authenticated, ini pengaman kedua)
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Harus login untuk mengunggah foto';
  END IF;

  v_size := COALESCE((NEW.metadata->>'size')::BIGINT, 0);
  IF v_size <= 0 OR v_size > 5 * 1024 * 1024 THEN
    RAISE EXCEPTION 'Ukuran foto maksimal 5MB';
  END IF;

  v_mime := COALESCE(NEW.metadata->>'mimetype', '');
  IF v_mime NOT IN ('image/jpeg', 'image/jpg', 'image/png', 'image/webp') THEN
    RAISE EXCEPTION 'Format foto harus JPG, PNG, atau WebP';
  END IF;

  -- struktur path: <folder>/<file>.<ext>, folder = nis atau 'anon'
  v_name := NEW.name;
  IF v_name !~ '^[A-Za-z0-9_-]+/[A-Za-z0-9_-]+\.(jpg|jpeg|png|webp)$' THEN
    RAISE EXCEPTION 'Nama file bukti tidak valid';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS validate_bukti_upload ON storage.objects;
CREATE TRIGGER validate_bukti_upload
  BEFORE INSERT ON storage.objects
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_bukti_upload();

-- ============================================================
-- 2) Audit monitoring: log aktivitas terakhir (admin only)
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_recent_audit(p_limit INT DEFAULT 50)
RETURNS TABLE(id INT, entity TEXT, entity_id INT, action TEXT, actor TEXT, detail JSONB, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin';
  END IF;
  RETURN QUERY
  SELECT a.id, a.entity, a.entity_id, a.action, a.actor, a.detail, a.created_at
  FROM public.audit_log a
  ORDER BY a.created_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200);
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_recent_audit(INT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_recent_audit(INT) TO authenticated;
