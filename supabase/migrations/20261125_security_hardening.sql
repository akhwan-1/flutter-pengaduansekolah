-- Migration: security hardening
-- Date: 2026-11-25
-- 1) Cabut semua EXECUTE role anon pada fungsi schema public
-- 2) Storage: hanya authenticated yang boleh upload
-- 3) Guard "own-or-admin" pada RPC yang mengembalikan data pribadi
-- 4) register_siswa_pending: hanya service role (dipakai Edge Function)

-- ============================================================
-- 1) Revoke anon pada SEMUA fungsi public
-- ============================================================
DO $$
DECLARE f record;
BEGIN
  FOR f IN
    SELECT p.oid::regprocedure AS sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
  LOOP
    BEGIN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM anon', f.sig);
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END LOOP;
END $$;

-- ============================================================
-- 2) Storage policies
-- ============================================================
DROP POLICY IF EXISTS "anon upload bukti" ON storage.objects;
CREATE POLICY "authenticated upload bukti" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'bukti-aspirasi');

-- Bucket publik: foto bukti kerusakan tidak sensitif dan aplikasi
-- menampilkan via getPublicUrl. Lihat docs/security_audit.md.
UPDATE storage.buckets SET public = true WHERE id = 'bukti-aspirasi';

-- ============================================================
-- 3) Helper: boleh membaca data dengan NIS tertentu?
-- ============================================================
CREATE OR REPLACE FUNCTION public.can_read_nis(p_nis TEXT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT auth.uid() IS NOT NULL AND (
    public.is_admin()
    OR COALESCE(p_nis, '') = COALESCE((SELECT nis FROM public.profiles WHERE id = auth.uid()), '')
  );
$$;

REVOKE EXECUTE ON FUNCTION public.can_read_nis(TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_read_nis(TEXT) TO authenticated;

-- ============================================================
-- 4a) verify_siswa — guard own-or-admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.verify_siswa(p_nis TEXT)
RETURNS TABLE(nis TEXT, nama TEXT, kelas TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang mengecek NIS tersebut';
  END IF;
  RETURN QUERY
  SELECT s.nis, s.nama, s.kelas
  FROM public.siswa s
  WHERE s.nis = p_nis;
END;
$$;

-- ============================================================
-- 4b) get_aspirasi_by_nis — guard own-or-admin
-- ============================================================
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
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang membaca aduan NIS tersebut';
  END IF;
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

-- ============================================================
-- 4c) get_feedback_by_aspirasi — guard own-or-admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_feedback_by_aspirasi(p_id_aspirasi INT, p_nis TEXT)
RETURNS TABLE(id INT, isi TEXT, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  RETURN QUERY
  SELECT f.id, f.isi, f.created_at
  FROM public.umpan_balik f
  JOIN public.aspirasi a ON a.id_aspirasi = f.id_aspirasi
  WHERE f.id_aspirasi = p_id_aspirasi AND a.nis = p_nis
  ORDER BY f.created_at;
END;
$$;

-- ============================================================
-- 4d) get_bukti_by_aspirasi — guard own-or-admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_bukti_by_aspirasi(p_id_aspirasi INT, p_nis TEXT)
RETURNS TABLE(id INT, url TEXT, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  RETURN QUERY
  SELECT b.id, b.url, b.created_at
  FROM public.aspirasi_bukti b
  JOIN public.aspirasi a ON a.id_aspirasi = b.id_aspirasi
  WHERE b.id_aspirasi = p_id_aspirasi AND a.nis = p_nis
  ORDER BY b.created_at;
END;
$$;

-- ============================================================
-- 4e) notifikasi — guard own-or-admin
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_notifikasi(p_nis TEXT)
RETURNS TABLE(id INT, judul TEXT, isi TEXT, dibaca BOOLEAN, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  RETURN QUERY
  SELECT n.id, n.judul, n.isi, n.dibaca, n.created_at
  FROM public.notifikasi n
  WHERE n.nis = p_nis
  ORDER BY n.created_at DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.mark_notifikasi_read(p_id INT, p_nis TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  UPDATE public.notifikasi SET dibaca = true
  WHERE id = p_id AND nis = p_nis;
END;
$$;

-- ============================================================
-- 4f) submit_aspirasi — hanya boleh atas nama NIS sendiri
-- ============================================================
-- Versi lama tanpa p_bukti (tanpa guard) dibuang
DROP FUNCTION IF EXISTS public.submit_aspirasi(TEXT, INT, TEXT, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.submit_aspirasi(
  p_nis TEXT,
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
DECLARE
  v_id INT;
  v_today_count INT;
  url TEXT;
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN
    RAISE EXCEPTION 'Hanya bisa mengajukan aduan atas nama sendiri';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.siswa WHERE nis = p_nis) THEN
    RAISE EXCEPTION 'NIS tidak terdaftar';
  END IF;
  IF p_lokasi IS NULL OR trim(p_lokasi) = '' THEN
    RAISE EXCEPTION 'Lokasi wajib diisi';
  END IF;
  IF p_keterangan IS NULL OR trim(p_keterangan) = '' THEN
    RAISE EXCEPTION 'Keterangan wajib diisi';
  END IF;

  -- rate limit: max 5 aduan per hari per NIS
  SELECT count(*) INTO v_today_count
  FROM public.aspirasi
  WHERE nis = p_nis AND created_at::date = now()::date;
  IF v_today_count >= 5 THEN
    RAISE EXCEPTION 'Batas 5 aduan per hari tercapai';
  END IF;

  INSERT INTO public.aspirasi (nis, id_kategori, lokasi, keterangan, solusi_diharapkan, status, progress)
  VALUES (p_nis, p_id_kategori, trim(p_lokasi), trim(p_keterangan), nullif(trim(p_solusi_diharapkan), ''), 'Menunggu', 0)
  RETURNING id_aspirasi INTO v_id;

  IF p_bukti IS NOT NULL THEN
    FOREACH url IN ARRAY p_bukti LOOP
      INSERT INTO public.aspirasi_bukti (id_aspirasi, url) VALUES (v_id, url);
    END LOOP;
  END IF;

  RETURN v_id;
END;
$$;

-- ============================================================
-- 4g) submit_aspirasi_anon — wajib login (bukan anon lagi)
-- ============================================================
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
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Harus login untuk mengajukan aduan';
  END IF;
  IF p_lokasi IS NULL OR trim(p_lokasi) = '' THEN RAISE EXCEPTION 'Lokasi wajib diisi'; END IF;
  IF p_keterangan IS NULL OR trim(p_keterangan) = '' THEN RAISE EXCEPTION 'Keterangan wajib diisi'; END IF;
  INSERT INTO public.aspirasi (nis, id_kategori, lokasi, keterangan, solusi_diharapkan, status, progress, is_anonymous)
  VALUES (NULL, p_id_kategori, trim(p_lokasi), trim(p_keterangan), nullif(trim(p_solusi_diharapkan), ''), 'Menunggu', 0, true)
  RETURNING id_aspirasi INTO v_id;
  IF p_bukti IS NOT NULL THEN
    FOREACH url IN ARRAY p_bukti LOOP
      INSERT INTO public.aspirasi_bukti (id_aspirasi, url) VALUES (v_id, url);
    END LOOP;
  END IF;
  RETURN v_id;
END;
$$;

-- ============================================================
-- 5) register_siswa_pending — hanya service role
--    (dipakai Edge Function register-student)
-- ============================================================
REVOKE EXECUTE ON FUNCTION public.register_siswa_pending(UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.register_siswa_pending(UUID, TEXT, TEXT, TEXT) TO service_role;

-- ============================================================
-- 6) Grants ulang untuk fungsi yang dipakai aplikasi (authenticated)
-- ============================================================
GRANT EXECUTE ON FUNCTION public.verify_siswa(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_kategori() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_aspirasi_by_nis(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_feedback_by_aspirasi(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_bukti_by_aspirasi(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_notifikasi(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_notifikasi_read(INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi(TEXT, INT, TEXT, TEXT, TEXT, TEXT[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi_anon(INT, TEXT, TEXT, TEXT, TEXT[]) TO authenticated;

