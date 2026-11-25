-- Jalankan SETELAH membuat user di Supabase Dashboard (Authentication -> Users -> Add user)
-- Email/password harus sama dengan yang dibuat di Dashboard.

-- Admin
INSERT INTO public.profiles (id, role)
SELECT id, 'admin' FROM auth.users WHERE email = 'admin@admin.app'
ON CONFLICT (id) DO NOTHING;

-- Siswa
INSERT INTO public.siswa (nis, nama, kelas) VALUES
  ('001','Andi','XII RPL 1'),
  ('002','Budi','XII RPL 1'),
  ('003','Citra','XII RPL 2'),
  ('004','Dewi','XII RPL 2'),
  ('005','Eko','XII RPL 3')
ON CONFLICT (nis) DO NOTHING;

INSERT INTO public.profiles (id, nis, role)
SELECT u.id, s.nis, 'siswa'
FROM auth.users u
JOIN public.siswa s ON s.nis = split_part(u.email, '@', 1)
WHERE u.email LIKE '%@siswa.app'
ON CONFLICT (id) DO NOTHING;