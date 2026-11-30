-- Migration: petugas kategori + auto-assign aduan by kategori
-- Date: 2026-11-30

-- 1) Kolom izin multi-kategori pada profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS allow_multi_kategori BOOLEAN NOT NULL DEFAULT false;

-- 2) Tabel relasi petugas - kategori
CREATE TABLE IF NOT EXISTS public.petugas_kategori (
  petugas_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  id_kategori INT NOT NULL REFERENCES public.kategori(id_kategori) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (petugas_id, id_kategori)
);
ALTER TABLE public.petugas_kategori ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "petugas manage own petugas_kategori" ON public.petugas_kategori;
CREATE POLICY "petugas manage own petugas_kategori" ON public.petugas_kategori FOR ALL
  USING (public.is_petugas() AND petugas_id = auth.uid())
  WITH CHECK (public.is_petugas() AND petugas_id = auth.uid());

DROP POLICY IF EXISTS "admin all petugas_kategori" ON public.petugas_kategori;
CREATE POLICY "admin all petugas_kategori" ON public.petugas_kategori FOR ALL
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- 3) RPC: ambil kategori petugas
CREATE OR REPLACE FUNCTION public.get_petugas_kategori(p_petugas UUID DEFAULT NULL)
RETURNS TABLE(id_kategori INT, ket_kategori TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_uid UUID;
BEGIN
  v_uid := COALESCE(p_petugas, auth.uid());
  IF v_uid IS NULL THEN RAISE EXCEPTION 'Tidak terautentikasi'; END IF;
  IF NOT (public.is_admin() OR v_uid = auth.uid()) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
  RETURN QUERY
  SELECT k.id_kategori, k.ket_kategori
  FROM public.petugas_kategori pk
  JOIN public.kategori k ON k.id_kategori = pk.id_kategori
  WHERE pk.petugas_id = v_uid
  ORDER BY k.id_kategori;
END;
$$;

-- 4) RPC: set kategori petugas
CREATE OR REPLACE FUNCTION public.set_petugas_kategori(p_ids INT[])
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_multi BOOLEAN;
BEGIN
  IF NOT public.is_petugas() THEN RAISE EXCEPTION 'Hanya petugas'; END IF;
  SELECT allow_multi_kategori INTO v_multi FROM public.profiles WHERE id = auth.uid();
  IF COALESCE(array_length(p_ids, 1), 0) > 1 AND NOT COALESCE(v_multi, false) THEN
    RAISE EXCEPTION 'Multi-kategori tidak diizinkan untuk akun ini';
  END IF;
  DELETE FROM public.petugas_kategori WHERE petugas_id = auth.uid();
  IF p_ids IS NOT NULL THEN
    INSERT INTO public.petugas_kategori (petugas_id, id_kategori)
    SELECT auth.uid(), x
    FROM unnest(p_ids) AS x
    WHERE EXISTS (SELECT 1 FROM public.kategori k WHERE k.id_kategori = x)
    ON CONFLICT DO NOTHING;
  END IF;
END;
$$;

-- 5) RPC: admin toggle multi-kategori
CREATE OR REPLACE FUNCTION public.set_petugas_multi_kategori(p_uid UUID, p_allowed BOOLEAN)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  UPDATE public.profiles
  SET allow_multi_kategori = p_allowed
  WHERE id = p_uid AND role = 'petugas';
  IF NOT FOUND THEN RAISE EXCEPTION 'Petugas tidak ditemukan'; END IF;
  -- jika dimatikan, sisakan satu kategori (yang paling awal)
  IF NOT p_allowed THEN
    DELETE FROM public.petugas_kategori
    WHERE petugas_id = p_uid
      AND id_kategori NOT IN (
        SELECT id_kategori FROM public.petugas_kategori
        WHERE petugas_id = p_uid
        ORDER BY created_at
        LIMIT 1
      );
  END IF;
END;
$$;

-- 6) Auto-assign petugas by kategori (beban aktif terkecil)
CREATE OR REPLACE FUNCTION public.auto_assign_petugas()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_petugas UUID;
BEGIN
  IF NEW.assigned_to IS NULL AND NEW.id_kategori IS NOT NULL THEN
    SELECT pk.petugas_id INTO v_petugas
    FROM public.petugas_kategori pk
    JOIN public.profiles p ON p.id = pk.petugas_id
    WHERE pk.id_kategori = NEW.id_kategori
      AND p.role = 'petugas'
      AND p.account_status = 'active'
    ORDER BY (
      SELECT count(*) FROM public.aspirasi a
      WHERE a.assigned_to = pk.petugas_id
        AND a.status IN ('Menunggu','Disetujui','Proses')
    ) ASC, p.created_at ASC
    LIMIT 1;
    NEW.assigned_to := v_petugas;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auto_assign_petugas ON public.aspirasi;
CREATE TRIGGER trg_auto_assign_petugas
  BEFORE INSERT ON public.aspirasi
  FOR EACH ROW EXECUTE FUNCTION public.auto_assign_petugas();

-- 7) Notifikasi/audit setelah auto-assign
CREATE OR REPLACE FUNCTION public.notify_auto_assignment()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_nis TEXT;
BEGIN
  IF NEW.assigned_to IS NOT NULL THEN
    SELECT nis INTO v_nis FROM public.profiles WHERE id = NEW.assigned_to;
    IF v_nis IS NOT NULL THEN
      INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
      VALUES (v_nis, 'Aduan ditugaskan', 'Aduan #' || NEW.id_aspirasi || ' ditugaskan kepada Anda', 'assign', NEW.id_aspirasi);
    END IF;
    INSERT INTO public.audit_log (entity, entity_id, action, actor, detail)
    VALUES ('aspirasi', NEW.id_aspirasi, 'auto_assign', 'system',
            jsonb_build_object('petugas_id', NEW.assigned_to));
  ELSE
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    SELECT nis, 'Aduan belum ditugaskan',
           'Aduan #' || NEW.id_aspirasi || ' belum memiliki petugas',
           'status', NEW.id_aspirasi
    FROM public.profiles
    WHERE role = 'admin' AND account_status = 'active';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_auto_assignment ON public.aspirasi;
CREATE TRIGGER trg_notify_auto_assignment
  AFTER INSERT ON public.aspirasi
  FOR EACH ROW EXECUTE FUNCTION public.notify_auto_assignment();

-- 8) Grants
GRANT EXECUTE ON FUNCTION public.get_petugas_kategori(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_petugas_kategori(INT[]) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_petugas_multi_kategori(UUID, BOOLEAN) TO authenticated;
