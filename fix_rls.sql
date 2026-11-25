-- Fix infinite recursion on profiles RLS
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin');
$$;

DROP POLICY IF EXISTS "user read own profile" ON profiles;
DROP POLICY IF EXISTS "user update own profile" ON profiles;
DROP POLICY IF EXISTS "admin read profiles" ON profiles;

CREATE POLICY "user read own profile" ON profiles FOR SELECT
  USING (id = auth.uid());
CREATE POLICY "user update own profile" ON profiles FOR UPDATE
  USING (id = auth.uid());
CREATE POLICY "admin read profiles" ON profiles FOR SELECT
  USING (public.is_admin());