-- Migration: hybrid auth + admin metrics + anonymous mode
-- Date: 2026-11-24

-- 1) Profile account status
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS account_status TEXT NOT NULL DEFAULT 'active'
    CHECK (account_status IN ('pending','active','disabled'));
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS approved_by UUID REFERENCES auth.users(id);
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS approved_at TIMESTAMPTZ;
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS login_attempts INT NOT NULL DEFAULT 0;
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS locked_until TIMESTAMPTZ;

UPDATE public.profiles
SET account_status = COALESCE(account_status, 'active')
WHERE account_status IS NULL;

-- 2) Anonymous complaint support
ALTER TABLE public.aspirasi
  ADD COLUMN IF NOT EXISTS is_anonymous BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE public.aspirasi
  ALTER COLUMN nis DROP NOT NULL;

-- 3) RPC: register pending (called after auth signup)
CREATE OR REPLACE FUNCTION public.register_siswa_pending(
  p_uid UUID,
  p_nis TEXT,
  p_nama TEXT,
  p_kelas TEXT
) RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.siswa WHERE nis = p_nis) THEN
    RAISE EXCEPTION 'NIS tidak terdaftar';
  END IF;
  IF EXISTS (SELECT 1 FROM public.profiles WHERE id = p_uid) THEN
    RAISE EXCEPTION 'Profil sudah ada';
  END IF;
  INSERT INTO public.profiles (id, nis, role, account_status)
  VALUES (p_uid, p_nis, 'siswa', 'pending');
  -- sync master data (optional)
  UPDATE public.siswa SET nama = COALESCE(NULLIF(p_nama,''), nama), kelas = COALESCE(NULLIF(p_kelas,''), kelas)
  WHERE nis = p_nis;
END;
$$;

-- 4) RPC: approve / reject siswa (admin only)
CREATE OR REPLACE FUNCTION public.approve_siswa(p_uid UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  UPDATE public.profiles
  SET account_status = 'active', approved_by = auth.uid(), approved_at = now(), login_attempts = 0, locked_until = NULL
  WHERE id = p_uid AND role = 'siswa';
  IF NOT FOUND THEN RAISE EXCEPTION 'Profil siswa tidak ditemukan'; END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.reject_siswa(p_uid UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  UPDATE public.profiles SET account_status = 'disabled' WHERE id = p_uid AND role = 'siswa';
END;
$$;

-- 5) RPC: admin dashboard metrics
CREATE OR REPLACE FUNCTION public.get_admin_dashboard_metrics()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total INT; v_menunggu INT; v_proses INT; v_selesai INT; v_overdue INT; v_avg_hours NUMERIC;
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  SELECT count(*) INTO v_total FROM public.aspirasi;
  SELECT count(*) INTO v_menunggu FROM public.aspirasi WHERE status='Menunggu';
  SELECT count(*) INTO v_proses FROM public.aspirasi WHERE status IN ('Disetujui','Proses');
  SELECT count(*) INTO v_selesai FROM public.aspirasi WHERE status='Selesai';
  SELECT count(*) INTO v_overdue FROM public.aspirasi WHERE sla_deadline IS NOT NULL AND sla_deadline < now() AND status <> 'Selesai';
  SELECT COALESCE(AVG(EXTRACT(EPOCH FROM (updated_at - created_at))/3600),0) INTO v_avg_hours
  FROM public.aspirasi WHERE status='Selesai';
  RETURN jsonb_build_object(
    'total', v_total, 'menunggu', v_menunggu, 'proses', v_proses,
    'selesai', v_selesai, 'overdue', v_overdue, 'avg_resolution_hours', v_avg_hours
  );
END;
$$;

-- 6) RPC: submit anonymous complaint
CREATE OR REPLACE FUNCTION public.submit_aspirasi_anon(
  p_id_kategori INT,
  p_lokasi TEXT,
  p_keterangan TEXT,
  p_solusi_diharapkan TEXT,
  p_bukti TEXT[] DEFAULT NULL
) RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_id INT; url TEXT;
BEGIN
  IF p_lokasi IS NULL OR trim(p_lokasi) = '' THEN RAISE EXCEPTION 'Lokasi wajib diisi'; END IF;
  IF p_keterangan IS NULL OR trim(p_keterangan) = '' THEN RAISE EXCEPTION 'Keterangan wajib diisi'; END IF;
  INSERT INTO public.aspirasi (nis, id_kategori, lokasi, keterangan, solusi_diharapkan, status, progress, is_anonymous)
  VALUES (NULL, p_id_kategori, trim(p_lokasi), trim(p_keterangan), nullif(trim(p_solusi_diharapkan),''), 'Menunggu', 0, true)
  RETURNING id_aspirasi INTO v_id;
  IF p_bukti IS NOT NULL THEN
    FOREACH url IN ARRAY p_bukti LOOP
      INSERT INTO public.aspirasi_bukti (id_aspirasi, url) VALUES (v_id, url);
    END LOOP;
  END IF;
  RETURN v_id;
END;
$$;

-- 7) Update get_aspirasi_by_nis (include phase2 columns)
DROP FUNCTION IF EXISTS public.get_aspirasi_by_nis(TEXT);
CREATE OR REPLACE FUNCTION public.get_aspirasi_by_nis(p_nis TEXT)
RETURNS TABLE(
  id_aspirasi INT,
  nis TEXT,
  id_kategori INT,
  ket_kategori TEXT,
  lokasi TEXT,
  keterangan TEXT,
  solusi_diharapkan TEXT,
  status TEXT,
  progress INT,
  prioritas TEXT,
  sla_deadline TIMESTAMPTZ,
  assigned_to UUID,
  is_anonymous BOOLEAN,
  created_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT a.id_aspirasi, a.nis, a.id_kategori, k.ket_kategori, a.lokasi, a.keterangan,
         a.solusi_diharapkan, a.status, a.progress, a.prioritas, a.sla_deadline, a.assigned_to,
         a.is_anonymous, a.created_at, a.updated_at
  FROM public.aspirasi a
  LEFT JOIN public.kategori k ON k.id_kategori = a.id_kategori
  WHERE a.nis = p_nis
  ORDER BY a.created_at DESC;
END;
$$;

-- 8) Grants
GRANT EXECUTE ON FUNCTION public.register_siswa_pending(UUID, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.approve_siswa(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_siswa(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi_anon(INT, TEXT, TEXT, TEXT, TEXT[]) TO anon, authenticated;

-- 9) Storage private
UPDATE storage.buckets SET public = false WHERE id = 'bukti-aspirasi';

-- 10) RLS policies for pending accounts (admin read)
DROP POLICY IF EXISTS "admin read profiles" ON public.profiles;
CREATE POLICY "admin read profiles" ON public.profiles FOR SELECT
  USING (public.is_admin());
