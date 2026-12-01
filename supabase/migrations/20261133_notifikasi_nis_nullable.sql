-- Migration: notifikasi nis nullable + mark all read
-- Date: 2026-12-01

-- 1) nis boleh NULL (notif ke admin)
ALTER TABLE public.notifikasi ALTER COLUMN nis DROP NOT NULL;

-- 2) mark_all_notifikasi_read
DROP FUNCTION IF EXISTS public.mark_all_notifikasi_read(TEXT);
CREATE OR REPLACE FUNCTION public.mark_all_notifikasi_read(p_nis TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_nis IS NULL THEN
    IF NOT public.is_admin() THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    UPDATE public.notifikasi SET dibaca = true WHERE nis IS NULL AND dibaca = false;
  ELSE
    IF NOT public.can_read_nis(p_nis) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    UPDATE public.notifikasi SET dibaca = true WHERE nis = p_nis AND dibaca = false;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.mark_all_notifikasi_read(TEXT) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.mark_all_notifikasi_read(TEXT) FROM anon;
