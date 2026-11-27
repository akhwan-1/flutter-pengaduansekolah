-- Migration: service loop — tracking code, two-way thread, public tracking,
-- notifications, SLA default, landing stats, duplicate detection.
-- Date: 2026-11-26

-- ============================================================
-- 0) Guard: anon EXECUTE pada RPC publik harus diberikan eksplisit
-- ============================================================

-- ============================================================
-- 1) Kolom baru di aspirasi
-- ============================================================
ALTER TABLE public.aspirasi
  ADD COLUMN IF NOT EXISTS tracking_code TEXT;
ALTER TABLE public.aspirasi
  ADD COLUMN IF NOT EXISTS first_response_at TIMESTAMPTZ;

-- Unik + not null setelah backfill
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'aspirasi_tracking_code_key') THEN
    -- backfill rows tanpa code
    UPDATE public.aspirasi
    SET tracking_code = upper(substr(md5(random()::text || id_aspirasi::text), 1, 4)
                       || '-' ||
                       upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4))
    WHERE tracking_code IS NULL;
    ALTER TABLE public.aspirasi ADD CONSTRAINT aspirasi_tracking_code_key UNIQUE (tracking_code);
  END IF;
END $$;

ALTER TABLE public.aspirasi
  ALTER COLUMN tracking_code SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_aspirasi_tracking ON public.aspirasi(tracking_code);

-- ============================================================
-- 2) umpan_balik: dua arah + dibaca
-- ============================================================
ALTER TABLE public.umpan_balik
  ADD COLUMN IF NOT EXISTS pengirim TEXT NOT NULL DEFAULT 'admin'
    CHECK (pengirim IN ('siswa','admin'));
ALTER TABLE public.umpan_balik
  ADD COLUMN IF NOT EXISTS dibaca BOOLEAN NOT NULL DEFAULT false;

-- RLS: siswa boleh INSERT reply (pengirim='siswa') pada aduannya sendiri
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='umpan_balik' AND policyname='siswa insert reply') THEN
    CREATE POLICY "siswa insert reply" ON public.umpan_balik FOR INSERT TO authenticated
      WITH CHECK (
        pengirim = 'siswa' AND EXISTS (
          SELECT 1 FROM public.aspirasi a
          WHERE a.id_aspirasi = umpan_balik.id_aspirasi
            AND (public.is_admin() OR a.nis = (SELECT nis FROM public.profiles WHERE id = auth.uid()))
        )
      );
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename='umpan_balik' AND policyname='siswa update read') THEN
    CREATE POLICY "siswa update read" ON public.umpan_balik FOR UPDATE TO authenticated
      USING (
        EXISTS (SELECT 1 FROM public.aspirasi a
                WHERE a.id_aspirasi = umpan_balik.id_aspirasi
                  AND (public.is_admin() OR a.nis = (SELECT nis FROM public.profiles WHERE id = auth.uid())))
      )
      WITH CHECK (dibaca = true);
  END IF;
END $$;

-- ============================================================
-- 3) notifikasi: aspirasi_id + tipe
-- ============================================================
ALTER TABLE public.notifikasi
  ADD COLUMN IF NOT EXISTS aspirasi_id INT REFERENCES public.aspirasi(id_aspirasi) ON DELETE CASCADE;
ALTER TABLE public.notifikasi
  ADD COLUMN IF NOT EXISTS tipe TEXT NOT NULL DEFAULT 'status';

-- ============================================================
-- 4) Trigger: SLA default + first_response + notifikasi reply
-- ============================================================
CREATE OR REPLACE FUNCTION public.set_sla_default()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (TG_OP = 'INSERT') THEN
    IF NEW.sla_deadline IS NULL THEN
      NEW.sla_deadline := NEW.created_at + INTERVAL '24 hours';
    END IF;
    IF NEW.tracking_code IS NULL THEN
      NEW.tracking_code := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4))
                          || '-' ||
                          upper(substr(md5(random()::text || clock_timestamp()::text), 5, 4));
    END IF;
    RETURN NEW;
  END IF;
  IF (OLD.status IS DISTINCT FROM NEW.status) THEN
    IF NEW.status = 'Proses' AND NEW.sla_deadline IS NULL THEN
      NEW.sla_deadline := now() + INTERVAL '3 days';
    END IF;
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (NEW.nis, 'Status diperbarui',
            'Status aduan #' || NEW.id_aspirasi || ' menjadi ' || NEW.status,
            'status', NEW.id_aspirasi);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sla_default ON public.aspirasi;
CREATE TRIGGER trg_sla_default
  BEFORE INSERT OR UPDATE ON public.aspirasi
  FOR EACH ROW EXECUTE FUNCTION public.set_sla_default();

-- replace notify_status_change (avoid dup)
DROP TRIGGER IF EXISTS trg_notify_status ON public.aspirasi;

-- Trigger reply → notifikasi + first_response
CREATE OR REPLACE FUNCTION public.notify_reply()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE v_nis TEXT;
BEGIN
  SELECT nis INTO v_nis FROM public.aspirasi WHERE id_aspirasi = NEW.id_aspirasi;
  IF NEW.pengirim = 'admin' THEN
    INSERT INTO public.notifikasi (nis, judul, isi, tipe, aspirasi_id)
    VALUES (v_nis, 'Balasan admin', 'Admin membalas aduan #' || NEW.id_aspirasi, 'balasan', NEW.id_aspirasi);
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

-- ============================================================
-- 5) RPC: public tracking (anon)
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_public_tracking(p_kode TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_row public.aspirasi;
  v_steps JSONB;
BEGIN
  SELECT * INTO v_row FROM public.aspirasi WHERE tracking_code = upper(trim(p_kode));
  IF NOT FOUND THEN
    RETURN jsonb_build_object('found', false);
  END IF;
  SELECT jsonb_agg(jsonb_build_object('status', t.status, 'at', t.created_at))
    INTO v_steps
  FROM public.audit_log t WHERE t.entity = 'aspirasi' AND t.entity_id = v_row.id_aspirasi;
  RETURN jsonb_build_object(
    'found', true,
    'id', v_row.id_aspirasi,
    'status', v_row.status,
    'progress', v_row.progress,
    'prioritas', v_row.prioritas,
    'kategori', (SELECT ket_kategori FROM public.kategori WHERE id_kategori = v_row.id_kategori),
    'created_at', v_row.created_at,
    'updated_at', v_row.updated_at,
    'sla_deadline', v_row.sla_deadline,
    'timeline', COALESCE(v_steps, '[]'::jsonb)
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_public_tracking(TEXT) TO anon, authenticated;

-- ============================================================
-- 6) RPC: landing stats (anon)
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_landing_stats()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total INT; v_selesai INT; v_avg NUMERIC; v_rate NUMERIC;
BEGIN
  SELECT count(*) INTO v_total FROM public.aspirasi;
  SELECT count(*) INTO v_selesai FROM public.aspirasi WHERE status = 'Selesai';
  SELECT COALESCE(AVG(EXTRACT(EPOCH FROM (COALESCE(first_response_at, updated_at) - created_at))/3600), 0)
    INTO v_avg FROM public.aspirasi;
  IF v_total > 0 THEN v_rate := (v_selesai::numeric / v_total::numeric) * 100; ELSE v_rate := 0; END IF;
  RETURN jsonb_build_object(
    'total', v_total,
    'selesai', v_selesai,
    'avg_response_hours', round(v_avg::numeric, 1),
    'resolution_rate', round(v_rate, 1)
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_landing_stats() TO anon, authenticated;

-- ============================================================
-- 7) RPC: find similar aspirasi (authenticated)
-- ============================================================
CREATE OR REPLACE FUNCTION public.find_similar_aspirasi(p_id_kategori INT, p_teks TEXT)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Harus login'; END IF;
  RETURN (
    SELECT COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id_aspirasi,
      'tracking_code', a.tracking_code,
      'status', a.status,
      'created_at', a.created_at
    )), '[]'::jsonb)
    FROM public.aspirasi a
    WHERE a.id_kategori = p_id_kategori
      AND a.created_at > now() - INTERVAL '30 days'
      AND a.keterangan ILIKE '%' || left(trim(p_teks), 40) || '%'
    LIMIT 5
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.find_similar_aspirasi(INT, TEXT) TO authenticated;

-- ============================================================
-- 8) RPC: get_feedback_by_aspirasi (include pengirim + dibaca)
-- ============================================================
DROP FUNCTION IF EXISTS public.get_feedback_by_aspirasi(INT, TEXT);
CREATE OR REPLACE FUNCTION public.get_feedback_by_aspirasi(p_id_aspirasi INT, p_nis TEXT)
RETURNS TABLE(id INT, isi TEXT, pengirim TEXT, dibaca BOOLEAN, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
  -- admin boleh membaca thread apapun
  IF NOT (public.is_admin() OR EXISTS (SELECT 1 FROM public.aspirasi a WHERE a.id_aspirasi = p_id_aspirasi AND a.nis = p_nis)) THEN
    RAISE EXCEPTION 'Tidak berwenang';
  END IF;
  RETURN QUERY
  SELECT f.id, f.isi, f.pengirim, f.dibaca, f.created_at
  FROM public.umpan_balik f
  WHERE f.id_aspirasi = p_id_aspirasi
  ORDER BY f.created_at;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_feedback_by_aspirasi(INT, TEXT) TO authenticated;

-- ============================================================
-- 9) notifikasi: include aspirasi_id + tipe di get_notifikasi
-- ============================================================
DROP FUNCTION IF EXISTS public.get_notifikasi(TEXT);
CREATE OR REPLACE FUNCTION public.get_notifikasi(p_nis TEXT)
RETURNS TABLE(id INT, judul TEXT, isi TEXT, dibaca BOOLEAN, tipe TEXT, aspirasi_id INT, created_at TIMESTAMPTZ)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.can_read_nis(p_nis) THEN RAISE EXCEPTION 'Tidak berwenang'; END IF;
  RETURN QUERY
  SELECT n.id, n.judul, n.isi, n.dibaca, n.tipe, n.aspirasi_id, n.created_at
  FROM public.notifikasi n
  WHERE n.nis = p_nis
  ORDER BY n.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_notifikasi(TEXT) TO authenticated;
