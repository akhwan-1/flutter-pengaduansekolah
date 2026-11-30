-- Migration: notifikasi admin (nis IS NULL) support for get_notifikasi / mark_notifikasi_read
-- Date: 2026-11-30

-- 1) get_notifikasi: support p_nis NULL for admin (notif target admin)
DROP FUNCTION IF EXISTS public.get_notifikasi(text);
CREATE FUNCTION public.get_notifikasi(p_nis TEXT)
RETURNS TABLE(id INT, judul TEXT, isi TEXT, dibaca BOOLEAN, tipe TEXT, aspirasi_id INT, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_nis IS NULL THEN
    IF NOT public.is_admin() THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    RETURN QUERY
      SELECT n.id, n.judul, n.isi, n.dibaca, n.tipe, n.aspirasi_id, n.created_at
      FROM public.notifikasi n
      WHERE n.nis IS NULL
      ORDER BY n.created_at DESC;
  ELSE
    IF NOT public.can_read_nis(p_nis) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    RETURN QUERY
      SELECT n.id, n.judul, n.isi, n.dibaca, n.tipe, n.aspirasi_id, n.created_at
      FROM public.notifikasi n
      WHERE n.nis = p_nis
      ORDER BY n.created_at DESC;
  END IF;
END;
$$;

-- 2) mark_notifikasi_read: support NULL for admin
DROP FUNCTION IF EXISTS public.mark_notifikasi_read(int, text);
CREATE FUNCTION public.mark_notifikasi_read(p_id INT, p_nis TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_nis IS NULL THEN
    IF NOT public.is_admin() THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    UPDATE public.notifikasi SET dibaca = true WHERE id = p_id AND nis IS NULL;
  ELSE
    IF NOT public.can_read_nis(p_nis) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
    UPDATE public.notifikasi SET dibaca = true WHERE id = p_id AND nis = p_nis;
  END IF;
END;
$$;

-- 3) RPC: admin-targeted notification insert helper (used by triggers already)
-- Ensure notifikasi rows for admin keep nis NULL (already default) - no change needed.
-- 4) Grants
GRANT EXECUTE ON FUNCTION public.get_notifikasi(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_notifikasi_read(INT, TEXT) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.get_notifikasi(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.mark_notifikasi_read(INT, TEXT) FROM anon;
