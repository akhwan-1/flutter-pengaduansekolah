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
  created_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT a.id_aspirasi, a.nis, a.id_kategori, k.ket_kategori, a.lokasi, a.keterangan,
         a.solusi_diharapkan, a.status, a.progress, a.created_at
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