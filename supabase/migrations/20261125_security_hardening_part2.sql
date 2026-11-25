-- Migration: security hardening part 2
-- Date: 2026-11-25
-- Revoke EXECUTE dari PUBLIC (grant default yang diwarisi semua role)
-- lalu grant ulang hanya ke authenticated (+ service_role untuk Edge Function).

DO $$
DECLARE f record;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure AS sig, p.proname
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
  LOOP
    BEGIN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon', f.sig);
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END LOOP;
END $$;

-- Grant ulang ke authenticated untuk semua fungsi yang dipakai aplikasi
GRANT EXECUTE ON FUNCTION public.can_read_nis(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.verify_siswa(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_kategori() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_aspirasi_by_nis(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_feedback_by_aspirasi(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_bukti_by_aspirasi(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_notifikasi(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_notifikasi_read(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi(TEXT, INT, TEXT, TEXT, TEXT, TEXT[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi_anon(INT, TEXT, TEXT, TEXT, TEXT[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_kategori() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_analytics() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_siswa(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_siswa(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.assign_aspirasi(INT, UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_prioritas_sla(INT, TEXT, TIMESTAMPTZ) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_audit_log(TEXT, INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_bukti_admin(INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_aspirasi_by_nis(TEXT) TO authenticated;

-- register_siswa_pending: hanya service role (Edge Function)
REVOKE EXECUTE ON FUNCTION public.register_siswa_pending(UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.register_siswa_pending(UUID, TEXT, TEXT, TEXT) TO service_role;
