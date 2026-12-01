-- Migration: realtime umpan_balik + drop submit_aspirasi_anon
-- Date: 2026-12-01

-- 1) Realtime publication
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'umpan_balik'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.umpan_balik;
  END IF;
END;
$$;

-- 2) Drop anonymous submission RPC (no longer used)
DROP FUNCTION IF EXISTS public.submit_aspirasi_anon(INT, TEXT, TEXT, TEXT, TEXT[]);
