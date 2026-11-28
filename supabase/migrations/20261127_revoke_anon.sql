-- Migration: revoke anon from all non-public functions (security hardening)
-- Date: 2026-11-27

DO $$
DECLARE f record;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure AS sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname NOT IN ('get_public_tracking', 'get_landing_stats')
  LOOP
    BEGIN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM anon', f.sig);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
  END LOOP;
END $$;

-- Triggers must not be callable via RPC at all
REVOKE EXECUTE ON FUNCTION public.notify_reply() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.set_sla_default() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.notify_status_change() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.audit_aspirasi_change() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.audit_feedback_insert() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.validate_bukti_upload() FROM PUBLIC, anon, authenticated;

-- Revoke anon explicitly from known sensitive functions
REVOKE EXECUTE ON FUNCTION public.find_similar_aspirasi(INT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_daily_counts() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_feedback_by_aspirasi(INT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_notifikasi(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_aspirasi_by_nis(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_bukti_by_aspirasi(INT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_bukti_admin(INT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_analytics() FROM anon;
REVOKE EXECUTE ON FUNCTION public.submit_aspirasi(TEXT, INT, TEXT, TEXT, TEXT, TEXT[]) FROM anon;
REVOKE EXECUTE ON FUNCTION public.submit_aspirasi_anon(INT, TEXT, TEXT, TEXT, TEXT[]) FROM anon;
REVOKE EXECUTE ON FUNCTION public.set_prioritas_sla(INT, TEXT, TIMESTAMPTZ) FROM anon;
REVOKE EXECUTE ON FUNCTION public.assign_aspirasi(INT, UUID, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.approve_siswa(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.reject_siswa(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.verify_siswa(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.mark_notifikasi_read(INT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.can_read_nis(TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.is_admin() FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_recent_audit(INT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_audit_log(TEXT, INT) FROM anon;