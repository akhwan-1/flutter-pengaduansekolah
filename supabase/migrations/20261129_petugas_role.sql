-- Migration: role petugas
-- Date: 2026-11-29

-- 1) Role check + migrasi teknisi -> petugas
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_role_check;
ALTER TABLE public.profiles
  ADD CONSTRAINT profiles_role_check CHECK (role IN ('siswa','admin','petugas'));

UPDATE public.profiles SET role = 'petugas' WHERE role = 'teknisi';

-- 2) umpan_balik pengirim check
ALTER TABLE public.umpan_balik DROP CONSTRAINT IF EXISTS umpan_balik_pengirim_check;
ALTER TABLE public.umpan_balik
  ADD CONSTRAINT umpan_balik_pengirim_check CHECK (pengirim IN ('siswa','admin','petugas'));

-- 3) Helpers
CREATE OR REPLACE FUNCTION public.is_petugas()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'petugas');
$$;

CREATE OR REPLACE FUNCTION public.is_staff()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('admin','petugas'));
$$;

REVOKE EXECUTE ON FUNCTION public.is_petugas() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.is_staff() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_petugas() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_staff() TO authenticated;

-- 4) RLS petugas
DROP POLICY IF EXISTS "petugas read assigned aspirasi" ON public.aspirasi;
CREATE POLICY "petugas read assigned aspirasi" ON public.aspirasi FOR SELECT
  USING (public.is_petugas() AND assigned_to = auth.uid());

DROP POLICY IF EXISTS "petugas read assigned bukti" ON public.aspirasi_bukti;
CREATE POLICY "petugas read assigned bukti" ON public.aspirasi_bukti FOR SELECT
  USING (public.is_petugas() AND EXISTS (
    SELECT 1 FROM public.aspirasi a
    WHERE a.id_aspirasi = aspirasi_bukti.id_aspirasi AND a.assigned_to = auth.uid()
  ));

DROP POLICY IF EXISTS "petugas read assigned feedback" ON public.umpan_balik;
CREATE POLICY "petugas read assigned feedback" ON public.umpan_balik FOR SELECT
  USING (public.is_petugas() AND EXISTS (
    SELECT 1 FROM public.aspirasi a
    WHERE a.id_aspirasi = umpan_balik.id_aspirasi AND a.assigned_to = auth.uid()
  ));

DROP POLICY IF EXISTS "petugas insert assigned feedback" ON public.umpan_balik;
CREATE POLICY "petugas insert assigned feedback" ON public.umpan_balik FOR INSERT
  WITH CHECK (
    public.is_petugas()
    AND pengirim = 'petugas'
    AND EXISTS (
      SELECT 1 FROM public.aspirasi a
      WHERE a.id_aspirasi = umpan_balik.id_aspirasi AND a.assigned_to = auth.uid()
    )
  );

DROP POLICY IF EXISTS "petugas read assigned audit" ON public.audit_log;
CREATE POLICY "petugas read assigned audit" ON public.audit_log FOR SELECT
  USING (
    public.is_petugas()
    AND entity = 'aspirasi'
    AND EXISTS (
      SELECT 1 FROM public.aspirasi a
      WHERE a.id_aspirasi = audit_log.entity_id AND a.assigned_to = auth.uid()
    )
  );

DROP POLICY IF EXISTS "petugas read own penugasan" ON public.penugasan;
CREATE POLICY "petugas read own penugasan" ON public.penugasan FOR SELECT
  USING (public.is_petugas() AND teknisi_id = auth.uid());

-- 5) RPC: admin set account status
CREATE OR REPLACE FUNCTION public.set_account_status(p_uid UUID, p_status TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  IF p_status NOT IN ('pending','active','disabled') THEN RAISE EXCEPTION 'Status tidak valid'; END IF;
  UPDATE public.profiles SET account_status = p_status WHERE id = p_uid;
  IF NOT FOUND THEN RAISE EXCEPTION 'Profil tidak ditemukan'; END IF;
END;
$$;

-- 6) RPC: assigned aspirasi for petugas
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
  tracking_code TEXT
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
         a.is_anonymous, a.created_at, a.updated_at, a.tracking_code
  FROM public.aspirasi a
  LEFT JOIN public.kategori k ON k.id_kategori = a.id_kategori
  WHERE (public.is_admin() AND a.assigned_to IS NOT NULL)
     OR (public.is_petugas() AND a.assigned_to = auth.uid())
  ORDER BY a.updated_at DESC NULLS LAST, a.created_at DESC;
END;
$$;

-- 7) RPC: petugas dashboard metrics
CREATE OR REPLACE FUNCTION public.get_petugas_dashboard_metrics()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_assigned INT; v_proses INT; v_selesai INT; v_overdue INT;
BEGIN
  IF NOT public.is_petugas() THEN RAISE EXCEPTION 'Hanya petugas'; END IF;
  SELECT count(*) INTO v_assigned FROM public.aspirasi WHERE assigned_to = auth.uid();
  SELECT count(*) INTO v_proses FROM public.aspirasi WHERE assigned_to = auth.uid() AND status IN ('Disetujui','Proses');
  SELECT count(*) INTO v_selesai FROM public.aspirasi WHERE assigned_to = auth.uid() AND status = 'Selesai';
  SELECT count(*) INTO v_overdue FROM public.aspirasi WHERE assigned_to = auth.uid() AND sla_deadline IS NOT NULL AND sla_deadline < now() AND status <> 'Selesai';
  RETURN jsonb_build_object('assigned', v_assigned, 'proses', v_proses, 'selesai', v_selesai, 'overdue', v_overdue);
END;
$$;

-- 8) RPC: petugas update status/progress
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
    WHERE id_aspirasi = p_id AND (assigned_to = auth.uid() OR public.is_admin())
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

-- 9) Update assign_aspirasi to notify petugas
CREATE OR REPLACE FUNCTION public.assign_aspirasi(p_id_aspirasi INT, p_teknisi_id UUID, p_catatan TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_nis TEXT;
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  INSERT INTO public.penugasan (id_aspirasi, teknisi_id, catatan)
  VALUES (p_id_aspirasi, p_teknisi_id, p_catatan);
  UPDATE public.aspirasi
  SET assigned_to = p_teknisi_id, updated_at = now()
  WHERE id_aspirasi = p_id_aspirasi;

  SELECT nis INTO v_nis FROM public.profiles WHERE id = p_teknisi_id;
  IF v_nis IS NOT NULL THEN
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (v_nis, 'Aduan ditugaskan', 'Aduan #' || p_id_aspirasi || ' ditugaskan kepada Anda', 'assign', p_id_aspirasi);
  END IF;

  INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', p_id_aspirasi, 'assign', COALESCE(auth.uid()::text,'system'),
          jsonb_build_object('petugas_id', p_teknisi_id, 'catatan', p_catatan));
END;
$$;

-- 10) Update notify_reply to treat petugas feedback as staff reply
CREATE OR REPLACE FUNCTION public.notify_reply()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_nis TEXT;
BEGIN
  SELECT nis INTO v_nis FROM public.aspirasi WHERE id_aspirasi = NEW.id_aspirasi;
  IF NEW.pengirim IN ('admin','petugas') THEN
    IF v_nis IS NOT NULL THEN
      INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
      VALUES (v_nis, 'Balasan petugas/admin', 'Petugas/admin membalas aduan #' || NEW.id_aspirasi, 'balasan', NEW.id_aspirasi);
    END IF;
    UPDATE public.aspirasi SET first_response_at = COALESCE(first_response_at, now())
      WHERE id_aspirasi = NEW.id_aspirasi;
  ELSE
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    SELECT nis, 'Balasan siswa', 'Siswa membalas aduan #' || NEW.id_aspirasi, 'balasan', NEW.id_aspirasi
    FROM public.profiles WHERE role = 'admin' AND account_status = 'active';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_reply ON public.umpan_balik;
CREATE TRIGGER trg_notify_reply
  AFTER INSERT ON public.umpan_balik
  FOR EACH ROW EXECUTE FUNCTION public.notify_reply();

-- 11) Grants
GRANT EXECUTE ON FUNCTION public.set_account_status(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_assigned_aspirasi() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_petugas_dashboard_metrics() TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_aspirasi_by_petugas(INT, TEXT, INT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.assign_aspirasi(INT, UUID, TEXT) TO authenticated;
