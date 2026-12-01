-- Migration: aspirasi_bantuan (petugas collaboration)
-- Date: 2026-12-01

-- 1) Tabel
CREATE TABLE IF NOT EXISTS public.aspirasi_bantuan (
  id SERIAL PRIMARY KEY,
  id_aspirasi INT NOT NULL REFERENCES public.aspirasi(id_aspirasi) ON DELETE CASCADE,
  petugas_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  diminta_oleh UUID NOT NULL REFERENCES auth.users(id),
  status TEXT NOT NULL DEFAULT 'menunggu' CHECK (status IN ('menunggu','diterima','ditolak','selesai')),
  catatan TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  responded_at TIMESTAMPTZ,
  UNIQUE (id_aspirasi, petugas_id)
);
CREATE INDEX IF NOT EXISTS idx_aspirasi_bantuan_aspirasi ON public.aspirasi_bantuan(id_aspirasi);
CREATE INDEX IF NOT EXISTS idx_aspirasi_bantuan_petugas ON public.aspirasi_bantuan(petugas_id);
ALTER TABLE public.aspirasi_bantuan ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "admin all aspirasi_bantuan" ON public.aspirasi_bantuan;
CREATE POLICY "admin all aspirasi_bantuan" ON public.aspirasi_bantuan FOR ALL
  USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "primary read aspirasi_bantuan" ON public.aspirasi_bantuan;
CREATE POLICY "primary read aspirasi_bantuan" ON public.aspirasi_bantuan FOR SELECT
  USING (diminta_oleh = auth.uid());

DROP POLICY IF EXISTS "helper read own aspirasi_bantuan" ON public.aspirasi_bantuan;
CREATE POLICY "helper read own aspirasi_bantuan" ON public.aspirasi_bantuan FOR SELECT
  USING (petugas_id = auth.uid());

-- 2) Helper function (SECURITY DEFINER) untuk policy (hindari recursion)
DROP FUNCTION IF EXISTS public.is_helper(INT);
CREATE OR REPLACE FUNCTION public.is_helper(p_id INT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.aspirasi_bantuan b
    WHERE b.id_aspirasi = p_id
      AND b.petugas_id = auth.uid()
      AND b.status IN ('menunggu','diterima')
  );
END;
$$;
GRANT EXECUTE ON FUNCTION public.is_helper(INT) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.is_helper(INT) FROM anon;

-- 3) Extend aspirasi SELECT for helper (menunggu/diterima)
DROP POLICY IF EXISTS "petugas read helped aspirasi" ON public.aspirasi;
CREATE POLICY "petugas read helped aspirasi" ON public.aspirasi FOR SELECT
  USING (public.is_petugas() AND public.is_helper(id_aspirasi));

-- 4) Extend umpan_balik SELECT/INSERT for helper
DROP POLICY IF EXISTS "petugas read helped feedback" ON public.umpan_balik;
CREATE POLICY "petugas read helped feedback" ON public.umpan_balik FOR SELECT
  USING (public.is_petugas() AND public.is_helper(id_aspirasi));

DROP POLICY IF EXISTS "petugas insert helped feedback" ON public.umpan_balik;
CREATE POLICY "petugas insert helped feedback" ON public.umpan_balik FOR INSERT
  WITH CHECK (
    public.is_petugas()
    AND pengirim = 'petugas'
    AND public.is_helper(id_aspirasi)
    AND EXISTS (SELECT 1 FROM public.aspirasi_bantuan b WHERE b.id_aspirasi = umpan_balik.id_aspirasi AND b.petugas_id = auth.uid() AND b.status = 'diterima')
  );

-- 5) Extend aspirasi_bukti & audit_log SELECT for helper
DROP POLICY IF EXISTS "petugas read helped bukti" ON public.aspirasi_bukti;
CREATE POLICY "petugas read helped bukti" ON public.aspirasi_bukti FOR SELECT
  USING (public.is_petugas() AND public.is_helper(id_aspirasi));

DROP POLICY IF EXISTS "petugas read helped audit" ON public.audit_log;
CREATE POLICY "petugas read helped audit" ON public.audit_log FOR SELECT
  USING (
    public.is_petugas()
    AND entity = 'aspirasi'
    AND public.is_helper(entity_id)
  );

-- 6) RPC: request help
DROP FUNCTION IF EXISTS public.request_petugas_bantuan(INT, UUID, TEXT);
CREATE OR REPLACE FUNCTION public.request_petugas_bantuan(p_id INT, p_petugas UUID, p_catatan TEXT)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid UUID; v_primary UUID; v_nis TEXT; v_new INT;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Tidak terautentikasi'; END IF;

  SELECT assigned_to INTO v_primary FROM public.aspirasi WHERE id_aspirasi = p_id;
  IF v_primary IS NULL THEN RAISE EXCEPTION 'Aduan belum ditugaskan'; END IF;
  IF v_primary <> v_uid AND NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya petugas utama yang bisa minta bantuan'; END IF;

  IF p_petugas = v_uid THEN RAISE EXCEPTION 'Tidak bisa minta bantuan ke diri sendiri'; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_petugas AND role = 'petugas' AND account_status = 'active') THEN
    RAISE EXCEPTION 'Petugas tidak valid/aktif';
  END IF;
  IF EXISTS (SELECT 1 FROM public.aspirasi_bantuan WHERE id_aspirasi = p_id AND petugas_id = p_petugas AND status IN ('menunggu','diterima')) THEN
    RAISE EXCEPTION 'Petugas ini sudah diminta/diterima';
  END IF;

  INSERT INTO public.aspirasi_bantuan (id_aspirasi, petugas_id, diminta_oleh, catatan, status)
  VALUES (p_id, p_petugas, v_uid, p_catatan, 'menunggu')
  RETURNING id INTO v_new;

  SELECT nis INTO v_nis FROM public.profiles WHERE id = p_petugas;
  IF v_nis IS NOT NULL THEN
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (v_nis, 'Permintaan bantuan', 'Anda diminta membantu aduan #' || p_id, 'bantuan', p_id);
  END IF;

  INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', p_id, 'request_help', COALESCE(auth.uid()::text,'system'),
          jsonb_build_object('helper', p_petugas, 'catatan', p_catatan));

  RETURN v_new;
END;
$$;

-- 7) RPC: respond help
DROP FUNCTION IF EXISTS public.respond_petugas_bantuan(INT, BOOLEAN);
CREATE OR REPLACE FUNCTION public.respond_petugas_bantuan(p_bantuan_id INT, p_accept BOOLEAN)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_row public.aspirasi_bantuan%ROWTYPE; v_primary_nis TEXT; v_helper_name TEXT;
BEGIN
  SELECT * INTO v_row FROM public.aspirasi_bantuan WHERE id = p_bantuan_id;
  IF v_row.id IS NULL THEN RAISE EXCEPTION 'Permintaan tidak ditemukan'; END IF;
  IF v_row.petugas_id <> auth.uid() THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
  IF v_row.status <> 'menunggu' THEN RAISE EXCEPTION 'Sudah direspons'; END IF;

  IF p_accept THEN
    UPDATE public.aspirasi_bantuan
    SET status = 'diterima', responded_at = now() WHERE id = p_bantuan_id;
  ELSE
    UPDATE public.aspirasi_bantuan
    SET status = 'ditolak', responded_at = now() WHERE id = p_bantuan_id;
  END IF;

  SELECT nis INTO v_primary_nis FROM public.profiles WHERE id = v_row.diminta_oleh;
  IF v_primary_nis IS NOT NULL THEN
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (v_primary_nis,
            CASE WHEN p_accept THEN 'Bantuan diterima' ELSE 'Bantuan ditolak' END,
            'Petugas ' || COALESCE((SELECT nama FROM public.siswa s WHERE s.nis = (SELECT nis FROM public.profiles WHERE id = auth.uid())), auth.uid()::text)
            || (CASE WHEN p_accept THEN ' menerima' ELSE ' menolak' END) || ' permintaan bantuan aduan #' || v_row.id_aspirasi,
            'bantuan', v_row.id_aspirasi);
  END IF;

  INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', v_row.id_aspirasi, CASE WHEN p_accept THEN 'accept_help' ELSE 'decline_help' END,
          COALESCE(auth.uid()::text,'system'),
          jsonb_build_object('helper', auth.uid(), 'bantuan_id', p_bantuan_id));
END;
$$;

-- 8) RPC: end help (primary or helper)
DROP FUNCTION IF EXISTS public.end_petugas_bantuan(INT);
CREATE OR REPLACE FUNCTION public.end_petugas_bantuan(p_bantuan_id INT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_row public.aspirasi_bantuan%ROWTYPE;
BEGIN
  SELECT * INTO v_row FROM public.aspirasi_bantuan WHERE id = p_bantuan_id;
  IF v_row.id IS NULL THEN RAISE EXCEPTION 'Tidak ditemukan'; END IF;
  IF v_row.diminta_oleh <> auth.uid() AND v_row.petugas_id <> auth.uid() THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  UPDATE public.aspirasi_bantuan SET status = 'selesai', responded_at = COALESCE(responded_at, now())
  WHERE id = p_bantuan_id AND status <> 'selesai';
  INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', v_row.id_aspirasi, 'end_help', COALESCE(auth.uid()::text,'system'),
          jsonb_build_object('bantuan_id', p_bantuan_id));
END;
$$;

-- 9) Extend update_aspirasi_by_petugas authorization: helper diterima boleh update
CREATE OR REPLACE FUNCTION public.update_aspirasi_by_petugas(
  p_id INT,
  p_status TEXT,
  p_progress INT,
  p_feedback TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_nis TEXT;
BEGIN
  IF NOT (public.is_petugas() OR public.is_admin()) THEN
    RAISE EXCEPTION 'Hanya petugas/admin';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM public.aspirasi
    WHERE id_aspirasi = p_id AND (
      assigned_to = auth.uid()
      OR public.is_admin()
      OR (public.is_petugas() AND EXISTS (SELECT 1 FROM public.aspirasi_bantuan b WHERE b.id_aspirasi = p_id AND b.petugas_id = auth.uid() AND b.status = 'diterima'))
    )
  ) THEN
    RAISE EXCEPTION 'Aduan tidak ditugaskan ke Anda';
  END IF;
  IF p_status = 'Ditolak' THEN
    RAISE EXCEPTION 'Petugas tidak boleh menolak aduan';
  END IF;
  IF p_status NOT IN ('Menunggu','Disetujui','Proses','Selesai') THEN
    RAISE EXCEPTION 'Status tidak valid';
  END IF;
  IF p_progress < 0 OR p_progress > 100 THEN
    RAISE EXCEPTION 'Progress tidak valid';
  END IF;

  UPDATE public.aspirasi
  SET status = p_status,
      progress = p_progress,
      updated_at = now()
  WHERE id_aspirasi = p_id;

  IF p_feedback IS NOT NULL AND trim(p_feedback) <> '' THEN
    INSERT INTO public.umpan_balik (id_aspirasi, admin_id, isi, pengirim)
    VALUES (p_id, auth.uid(), trim(p_feedback), 'petugas');
  END IF;

  INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', p_id, 'update_status', COALESCE(auth.uid()::text,'system'),
          jsonb_build_object('status', p_status, 'progress', p_progress, 'by', 'petugas'));

  SELECT nis INTO v_nis FROM public.aspirasi WHERE id_aspirasi = p_id;
  IF v_nis IS NOT NULL THEN
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (v_nis, 'Status diperbarui', 'Status aduan #' || p_id || ' menjadi ' || p_status, 'status', p_id);
  END IF;
END;
$$;

-- 10) get_assigned_aspirasi: include helped aduan + is_helper column
DROP FUNCTION IF EXISTS public.get_assigned_aspirasi();
CREATE OR REPLACE FUNCTION public.get_assigned_aspirasi()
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
  updated_at TIMESTAMPTZ,
  tracking_code TEXT,
  is_helper BOOLEAN,
  bantuan_status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT (public.is_petugas() OR public.is_admin()) THEN
    RAISE EXCEPTION 'Hanya petugas/admin';
  END IF;
  RETURN QUERY
  SELECT a.id_aspirasi, a.nis, a.id_kategori, k.ket_kategori, a.lokasi, a.keterangan,
         a.solusi_diharapkan, a.status, a.progress, a.prioritas, a.sla_deadline, a.assigned_to,
         a.is_anonymous, a.created_at, a.updated_at, a.tracking_code,
         (public.is_petugas() AND EXISTS (SELECT 1 FROM public.aspirasi_bantuan b WHERE b.id_aspirasi = a.id_aspirasi AND b.petugas_id = auth.uid() AND b.status IN ('menunggu','diterima'))) AS is_helper,
         (SELECT b.status FROM public.aspirasi_bantuan b WHERE b.id_aspirasi = a.id_aspirasi AND b.petugas_id = auth.uid() ORDER BY b.created_at DESC LIMIT 1) AS bantuan_status
  FROM public.aspirasi a
  LEFT JOIN public.kategori k ON k.id_kategori = a.id_kategori
  WHERE (public.is_admin() AND a.assigned_to IS NOT NULL)
     OR (public.is_petugas() AND a.assigned_to = auth.uid())
     OR (public.is_petugas() AND EXISTS (SELECT 1 FROM public.aspirasi_bantuan b WHERE b.id_aspirasi = a.id_aspirasi AND b.petugas_id = auth.uid() AND b.status IN ('menunggu','diterima')))
  ORDER BY a.updated_at DESC NULLS LAST, a.created_at DESC;
END;
$$;

-- 11) Grants
GRANT EXECUTE ON FUNCTION public.request_petugas_bantuan(INT, UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.respond_petugas_bantuan(INT, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.end_petugas_bantuan(INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_assigned_aspirasi() TO authenticated;
REVOKE EXECUTE ON FUNCTION public.request_petugas_bantuan(INT, UUID, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.respond_petugas_bantuan(INT, BOOLEAN) FROM anon;
REVOKE EXECUTE ON FUNCTION public.end_petugas_bantuan(INT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_assigned_aspirasi() FROM anon;
