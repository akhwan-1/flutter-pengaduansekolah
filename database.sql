-- Database schema untuk Aplikasi Pengaduan Sarana Sekolah
-- Jalankan di Supabase SQL Editor

-- siswa
CREATE TABLE IF NOT EXISTS siswa (
  nis TEXT PRIMARY KEY,
  nama TEXT NOT NULL,
  kelas TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- kategori
CREATE TABLE IF NOT EXISTS kategori (
  id_kategori SERIAL PRIMARY KEY,
  ket_kategori TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- aspirasi
CREATE TABLE IF NOT EXISTS aspirasi (
  id_aspirasi SERIAL PRIMARY KEY,
  nis TEXT NOT NULL REFERENCES siswa(nis) ON DELETE CASCADE,
  id_kategori INT NOT NULL REFERENCES kategori(id_kategori),
  lokasi TEXT NOT NULL,
  keterangan TEXT NOT NULL,
  solusi_diharapkan TEXT,
  status TEXT NOT NULL DEFAULT 'Menunggu'
    CHECK (status IN ('Menunggu','Disetujui','Ditolak','Proses','Selesai')),
  progress INT NOT NULL DEFAULT 0 CHECK (progress BETWEEN 0 AND 100),
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- umpan balik
CREATE TABLE IF NOT EXISTS umpan_balik (
  id SERIAL PRIMARY KEY,
  id_aspirasi INT NOT NULL REFERENCES aspirasi(id_aspirasi) ON DELETE CASCADE,
  admin_id UUID NOT NULL REFERENCES auth.users(id),
  isi TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- profil
CREATE TABLE IF NOT EXISTS profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  nis TEXT REFERENCES siswa(nis),
  role TEXT NOT NULL CHECK (role IN ('siswa','admin')),
  created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS
ALTER TABLE siswa ENABLE ROW LEVEL SECURITY;
ALTER TABLE kategori ENABLE ROW LEVEL SECURITY;
ALTER TABLE aspirasi ENABLE ROW LEVEL SECURITY;
ALTER TABLE umpan_balik ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- siswa policies
CREATE POLICY "admin all siswa" ON siswa FOR ALL
  USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'));

CREATE POLICY "siswa read own" ON siswa FOR SELECT
  USING (nis = (SELECT nis FROM profiles WHERE id = auth.uid()));

-- kategori policies
CREATE POLICY "auth read kategori" ON kategori FOR SELECT
  USING (auth.uid() IS NOT NULL);
CREATE POLICY "admin write kategori" ON kategori FOR ALL
  USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'));

-- aspirasi policies
CREATE POLICY "siswa insert aspirasi" ON aspirasi FOR INSERT
  WITH CHECK (nis = (SELECT nis FROM profiles WHERE id = auth.uid()));
CREATE POLICY "siswa read own aspirasi" ON aspirasi FOR SELECT
  USING (nis = (SELECT nis FROM profiles WHERE id = auth.uid()));
CREATE POLICY "admin all aspirasi" ON aspirasi FOR ALL
  USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'))
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'));

-- umpan_balik policies
CREATE POLICY "admin insert feedback" ON umpan_balik FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'));
CREATE POLICY "admin read feedback" ON umpan_balik FOR SELECT
  USING (EXISTS (SELECT 1 FROM profiles p WHERE p.id = auth.uid() AND p.role='admin'));
CREATE POLICY "siswa read own feedback" ON umpan_balik FOR SELECT
  USING (EXISTS (SELECT 1 FROM aspirasi a JOIN profiles p ON p.nis=a.nis WHERE a.id_aspirasi=umpan_balik.id_aspirasi AND p.id=auth.uid()));

-- helper function (avoid RLS recursion)
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin');
$$;

-- profiles policies
CREATE POLICY "user read own profile" ON profiles FOR SELECT
  USING (id = auth.uid());
CREATE POLICY "user update own profile" ON profiles FOR UPDATE
  USING (id = auth.uid());
CREATE POLICY "admin read profiles" ON profiles FOR SELECT
  USING (public.is_admin());

-- Pastikan token columns tidak NULL (hindari "Database error querying schema")
UPDATE auth.users SET
  confirmation_token = COALESCE(confirmation_token, ''),
  recovery_token = COALESCE(recovery_token, ''),
  email_change_token_new = COALESCE(email_change_token_new, ''),
  email_change = COALESCE(email_change, ''),
  email_change_token_current = COALESCE(email_change_token_current, ''),
  phone_change = COALESCE(phone_change, ''),
  phone_change_token = COALESCE(phone_change_token, ''),
  reauthentication_token = COALESCE(reauthentication_token, '');

ALTER TABLE auth.users ALTER COLUMN confirmation_token SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN recovery_token SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN email_change_token_new SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN email_change SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN email_change_token_current SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN phone_change SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN phone_change_token SET DEFAULT '';
ALTER TABLE auth.users ALTER COLUMN reauthentication_token SET DEFAULT '';
  ('Kerusakan Meja/Kursi'),
  ('Kerusakan Listrik'),
  ('Kebersihan'),
  ('Fasilitas Toilet'),
  ('Lainnya')
ON CONFLICT DO NOTHING;
-- RPC untuk akses siswa tanpa login (NIS sebagai verifikasi)
-- Jalankan di Supabase SQL Editor

CREATE OR REPLACE FUNCTION public.verify_siswa(p_nis text)
RETURNS TABLE(nis text, nama text, kelas text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT s.nis, s.nama, s.kelas
  FROM public.siswa s
  WHERE s.nis = p_nis;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_kategori()
RETURNS TABLE(id_kategori int, ket_kategori text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT k.id_kategori, k.ket_kategori
  FROM public.kategori k
  ORDER BY k.id_kategori;
END;
$$;

CREATE OR REPLACE FUNCTION public.submit_aspirasi(
  p_nis text,
  p_id_kategori int,
  p_lokasi text,
  p_keterangan text,
  p_solusi_diharapkan text
) RETURNS int
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_id int;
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

  INSERT INTO public.aspirasi (nis, id_kategori, lokasi, keterangan, solusi_diharapkan, status, progress)
  VALUES (p_nis, p_id_kategori, trim(p_lokasi), trim(p_keterangan), nullif(trim(p_solusi_diharapkan), ''), 'Menunggu', 0)
  RETURNING id_aspirasi INTO v_id;

  RETURN v_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_aspirasi_by_nis(p_nis text)
RETURNS TABLE(
  id_aspirasi int,
  nis text,
  id_kategori int,
  ket_kategori text,
  lokasi text,
  keterangan text,
  solusi_diharapkan text,
  status text,
  progress int,
  prioritas text,
  sla_deadline timestamptz,
  assigned_to uuid,
  created_at timestamptz,
  updated_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT a.id_aspirasi, a.nis, a.id_kategori, k.ket_kategori, a.lokasi, a.keterangan,
         a.solusi_diharapkan, a.status, a.progress, a.prioritas, a.sla_deadline, a.assigned_to,
         a.created_at, a.updated_at
  FROM public.aspirasi a
  LEFT JOIN public.kategori k ON k.id_kategori = a.id_kategori
  WHERE a.nis = p_nis
  ORDER BY a.created_at DESC;
END;
$$;

CREATE OR REPLACE FUNCTION public.get_feedback_by_aspirasi(p_id_aspirasi int, p_nis text)
RETURNS TABLE(id int, isi text, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT f.id, f.isi, f.created_at
  FROM public.umpan_balik f
  JOIN public.aspirasi a ON a.id_aspirasi = f.id_aspirasi
  WHERE f.id_aspirasi = p_id_aspirasi AND a.nis = p_nis
  ORDER BY f.created_at;
END;
$$;

-- Grant execute to anon & authenticated
GRANT EXECUTE ON FUNCTION public.verify_siswa(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_kategori() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.submit_aspirasi(text, int, text, text, text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_aspirasi_by_nis(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_feedback_by_aspirasi(int, text) TO anon, authenticated;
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
-- Phase 2: Assignment, SLA, prioritas, RBAC, analitik

-- Prioritas & SLA di aspirasi
ALTER TABLE aspirasi ADD COLUMN IF NOT EXISTS prioritas TEXT NOT NULL DEFAULT 'normal' CHECK (prioritas IN ('rendah','normal','tinggi'));
ALTER TABLE aspirasi ADD COLUMN IF NOT EXISTS sla_deadline TIMESTAMPTZ;
ALTER TABLE aspirasi ADD COLUMN IF NOT EXISTS assigned_to UUID REFERENCES auth.users(id);

-- Tabel penugasan
CREATE TABLE IF NOT EXISTS penugasan (
  id SERIAL PRIMARY KEY,
  id_aspirasi INT NOT NULL REFERENCES aspirasi(id_aspirasi) ON DELETE CASCADE,
  teknisi_id UUID REFERENCES auth.users(id),
  status TEXT NOT NULL DEFAULT 'ditugaskan' CHECK (status IN ('ditugaskan','diproses','selesai')),
  catatan TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- Tabel role admin
CREATE TABLE IF NOT EXISTS admin_roles (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL CHECK (role IN ('superadmin','admin','teknisi','viewer')),
  created_at TIMESTAMPTZ DEFAULT now()
);

-- RLS
ALTER TABLE penugasan ENABLE ROW LEVEL SECURITY;
ALTER TABLE admin_roles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "admin all penugasan" ON penugasan FOR ALL
  USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY "admin read roles" ON admin_roles FOR SELECT
  USING (public.is_admin());

-- RPC assign
CREATE OR REPLACE FUNCTION public.assign_aspirasi(p_id_aspirasi int, p_teknisi_id uuid, p_catatan text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  INSERT INTO penugasan (id_aspirasi, teknisi_id, catatan) VALUES (p_id_aspirasi, p_teknisi_id, p_catatan);
  UPDATE aspirasi SET assigned_to = p_teknisi_id, updated_at = now() WHERE id_aspirasi = p_id_aspirasi;
  INSERT INTO audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', p_id_aspirasi, 'assign', COALESCE(auth.uid()::text,'system'), jsonb_build_object('teknisi_id', p_teknisi_id, 'catatan', p_catatan));
END;
$$;

-- RPC update prioritas & SLA
CREATE OR REPLACE FUNCTION public.set_prioritas_sla(p_id_aspirasi int, p_prioritas text, p_sla_deadline timestamptz)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  UPDATE aspirasi SET prioritas = p_prioritas, sla_deadline = p_sla_deadline, updated_at = now()
  WHERE id_aspirasi = p_id_aspirasi;
  INSERT INTO audit_log (entity, entity_id, action, actor, detail)
  VALUES ('aspirasi', p_id_aspirasi, 'set_prioritas_sla', COALESCE(auth.uid()::text,'system'), jsonb_build_object('prioritas', p_prioritas, 'sla_deadline', p_sla_deadline));
END;
$$;

-- RPC analitik ringkas
CREATE OR REPLACE FUNCTION public.get_analytics()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_total int;
  v_menunggu int;
  v_proses int;
  v_selesai int;
  v_overdue int;
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'Hanya admin'; END IF;
  SELECT count(*) INTO v_total FROM aspirasi;
  SELECT count(*) INTO v_menunggu FROM aspirasi WHERE status='Menunggu';
  SELECT count(*) INTO v_proses FROM aspirasi WHERE status IN ('Disetujui','Proses');
  SELECT count(*) INTO v_selesai FROM aspirasi WHERE status='Selesai';
  SELECT count(*) INTO v_overdue FROM aspirasi WHERE sla_deadline IS NOT NULL AND sla_deadline < now() AND status <> 'Selesai';
  RETURN jsonb_build_object('total', v_total, 'menunggu', v_menunggu, 'proses', v_proses, 'selesai', v_selesai, 'overdue', v_overdue);
END;
$$;

-- Grants
GRANT EXECUTE ON FUNCTION public.assign_aspirasi(int, uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_prioritas_sla(int, text, timestamptz) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_analytics() TO authenticated;
