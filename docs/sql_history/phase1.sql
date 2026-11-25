-- Phase 1: Bukti foto, notifikasi, audit log, keamanan

-- Tabel bukti
CREATE TABLE IF NOT EXISTS aspirasi_bukti (
  id SERIAL PRIMARY KEY,
  id_aspirasi INT NOT NULL REFERENCES aspirasi(id_aspirasi) ON DELETE CASCADE,
  url TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Tabel notifikasi siswa
CREATE TABLE IF NOT EXISTS notifikasi (
  id SERIAL PRIMARY KEY,
  nis TEXT NOT NULL REFERENCES siswa(nis) ON DELETE CASCADE,
  judul TEXT NOT NULL,
  isi TEXT NOT NULL,
  dibaca BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Tabel audit log
CREATE TABLE IF NOT EXISTS audit_log (
  id SERIAL PRIMARY KEY,
  entity TEXT NOT NULL,
  entity_id INT NOT NULL,
  action TEXT NOT NULL,
  actor TEXT,
  detail JSONB,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS
ALTER TABLE aspirasi_bukti ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifikasi ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;

-- Admin policies
CREATE POLICY "admin all bukti" ON aspirasi_bukti FOR ALL
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "admin all notifikasi" ON notifikasi FOR ALL
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "admin read audit" ON audit_log FOR SELECT
  USING (public.is_admin());

-- Trigger audit aspirasi (status/progress)
CREATE OR REPLACE FUNCTION public.audit_aspirasi_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (OLD.status IS DISTINCT FROM NEW.status OR OLD.progress IS DISTINCT FROM NEW.progress) THEN
    INSERT INTO audit_log (entity, entity_id, action, actor, detail)
    VALUES ('aspirasi', NEW.id_aspirasi, 'update', COALESCE(auth.uid()::text, 'system'),
            jsonb_build_object('old_status', OLD.status, 'new_status', NEW.status,
                               'old_progress', OLD.progress, 'new_progress', NEW.progress));
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_aspirasi ON aspirasi;
CREATE TRIGGER trg_audit_aspirasi
  AFTER UPDATE ON aspirasi
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_aspirasi_change();

-- Trigger audit feedback
CREATE OR REPLACE FUNCTION public.audit_feedback_insert()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO audit_log (entity, entity_id, action, actor, detail)
  VALUES ('umpan_balik', NEW.id, 'insert', COALESCE(NEW.admin_id::text, 'system'),
          jsonb_build_object('id_aspirasi', NEW.id_aspirasi, 'isi', NEW.isi));
  -- notifikasi ke siswa
  INSERT INTO notifikasi (nis, judul, isi)
  SELECT a.nis, 'Feedback baru', NEW.isi
  FROM aspirasi a WHERE a.id_aspirasi = NEW.id_aspirasi;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_feedback ON umpan_balik;
CREATE TRIGGER trg_audit_feedback
  AFTER INSERT ON umpan_balik
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_feedback_insert();

-- Trigger notifikasi status
CREATE OR REPLACE FUNCTION public.notify_status_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF (OLD.status IS DISTINCT FROM NEW.status) THEN
    INSERT INTO notifikasi (nis, judul, isi)
    VALUES (NEW.nis, 'Status diperbarui', 'Status aduan #' || NEW.id_aspirasi || ' menjadi ' || NEW.status);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_status ON aspirasi;
CREATE TRIGGER trg_notify_status
  AFTER UPDATE ON aspirasi
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_status_change();

-- Update RPC submit_aspirasi to accept bukti array
CREATE OR REPLACE FUNCTION public.submit_aspirasi(
  p_nis text,
  p_id_kategori int,
  p_lokasi text,
  p_keterangan text,
  p_solusi_diharapkan text,
  p_bukti text[] DEFAULT NULL
) RETURNS int
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_id int;
  v_today_count int;
  url text;
BEGIN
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

-- RPC get bukti
CREATE OR REPLACE FUNCTION public.get_bukti_by_aspirasi(p_id_aspirasi int, p_nis text)
RETURNS TABLE(id int, url text, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT b.id, b.url, b.created_at
  FROM public.aspirasi_bukti b
  JOIN public.aspirasi a ON a.id_aspirasi = b.id_aspirasi
  WHERE b.id_aspirasi = p_id_aspirasi AND a.nis = p_nis
  ORDER BY b.created_at;
END;
$$;

-- RPC notifikasi
CREATE OR REPLACE FUNCTION public.get_notifikasi(p_nis text)
RETURNS TABLE(id int, judul text, isi text, dibaca boolean, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT n.id, n.judul, n.isi, n.dibaca, n.created_at
  FROM public.notifikasi n
  WHERE n.nis = p_nis
  ORDER BY n.created_at DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.mark_notifikasi_read(p_id int, p_nis text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE public.notifikasi SET dibaca = true
  WHERE id = p_id AND nis = p_nis;
END;
$$;

-- RPC audit log (admin only enforced by RLS? function security definer; check admin)
CREATE OR REPLACE FUNCTION public.get_audit_log(p_entity text, p_entity_id int)
RETURNS TABLE(id int, action text, actor text, detail jsonb, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin';
  END IF;
  RETURN QUERY
  SELECT a.id, a.action, a.actor, a.detail, a.created_at
  FROM public.audit_log a
  WHERE a.entity = p_entity AND a.entity_id = p_entity_id
  ORDER BY a.created_at DESC;
END;
$$;

-- RPC admin list bukti
CREATE OR REPLACE FUNCTION public.get_bukti_admin(p_id_aspirasi int)
RETURNS TABLE(id int, url text, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin';
  END IF;
  RETURN QUERY
  SELECT b.id, b.url, b.created_at
  FROM public.aspirasi_bukti b
  WHERE b.id_aspirasi = p_id_aspirasi
  ORDER BY b.created_at;
END;
$$;

-- Grants
GRANT EXECUTE ON FUNCTION public.get_bukti_by_aspirasi(int, text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_notifikasi(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_notifikasi_read(int, text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi(text, int, text, text, text, text[]) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_bukti_admin(int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_audit_log(text, int) TO authenticated;

-- Storage bucket & policies
INSERT INTO storage.buckets (id, name, public) VALUES ('bukti-aspirasi', 'bukti-aspirasi', true)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "anon upload bukti" ON storage.objects FOR INSERT
  TO anon WITH CHECK (bucket_id = 'bukti-aspirasi');
CREATE POLICY "public read bukti" ON storage.objects FOR SELECT
  TO anon USING (bucket_id = 'bukti-aspirasi');