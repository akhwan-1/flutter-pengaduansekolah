-- Migration: fix get_audit_log RPC to include entity/entity_id columns
-- so AuditLog.fromMap parsing in admin detail page no longer throws.
DROP FUNCTION IF EXISTS public.get_audit_log(text, int);
CREATE FUNCTION public.get_audit_log(p_entity text, p_entity_id int)
RETURNS TABLE(id int, entity text, entity_id int, action text, actor text, detail jsonb, created_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Hanya admin';
  END IF;
  RETURN QUERY
  SELECT a.id, a.entity, a.entity_id, a.action, a.actor, a.detail, a.created_at
  FROM public.audit_log a
  WHERE a.entity = p_entity AND a.entity_id = p_entity_id
  ORDER BY a.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_audit_log(text, int) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.get_audit_log(text, int) FROM anon;
