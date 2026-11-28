-- Fix public tracking: drop internal id, expose tracking_code, fix timeline (audit_log has no status column)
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
  SELECT jsonb_agg(jsonb_build_object(
        'status', t.detail->>'new_status',
        'at', t.created_at) ORDER BY t.created_at)
    INTO v_steps
  FROM public.audit_log t
  WHERE t.entity = 'aspirasi'
    AND t.entity_id = v_row.id_aspirasi
    AND t.detail ? 'new_status';
  RETURN jsonb_build_object(
    'found', true,
    'tracking_code', v_row.tracking_code,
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
