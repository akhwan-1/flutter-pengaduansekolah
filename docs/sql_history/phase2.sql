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