-- Fix auth users for Pengaduan Sarana Sekolah
-- Hapus user lama (domain .local/.app) lalu buat ulang dengan domain valid

DO $$
DECLARE
  admin_uid uuid := gen_random_uuid();
  siswa_uids uuid[] := ARRAY[gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid()];
  nis_list text[] := ARRAY['001','002','003','004','005'];
  nama_list text[] := ARRAY['Andi','Budi','Citra','Dewi','Eko'];
  kelas_list text[] := ARRAY['XII RPL 1','XII RPL 1','XII RPL 2','XII RPL 2','XII RPL 3'];
  i int;
  uid uuid;
BEGIN
  -- hapus identitas & user lama
  DELETE FROM auth.identities
  WHERE provider='email' AND (
        identity_data->>'email' LIKE '%@admin.local'
     OR identity_data->>'email' LIKE '%@siswa.local'
     OR identity_data->>'email' LIKE '%@admin.app'
     OR identity_data->>'email' LIKE '%@siswa.app');

  DELETE FROM auth.users
  WHERE email LIKE '%@admin.local'
     OR email LIKE '%@siswa.local'
     OR email LIKE '%@admin.app'
     OR email LIKE '%@siswa.app';

  -- admin
  INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data)
  VALUES (admin_uid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
          'admin@admin.app', crypt('admin123', gen_salt('bf')), now(), now(), now(),
          '{"provider":"email","providers":["email"]}', '{}');
  INSERT INTO auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
  VALUES (gen_random_uuid(), admin_uid,
          jsonb_build_object('sub', admin_uid::text, 'email', 'admin@admin.app'),
          'email', 'admin@admin.app', now(), now(), now());

  -- siswa
  FOR i IN 1..5 LOOP
    uid := siswa_uids[i];
    INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data)
    VALUES (uid, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
            nis_list[i] || '@siswa.app', crypt('siswa123', gen_salt('bf')), now(), now(), now(),
            '{"provider":"email","providers":["email"]}', '{}');
    INSERT INTO auth.identities (id, user_id, identity_data, provider, provider_id, last_sign_in_at, created_at, updated_at)
    VALUES (gen_random_uuid(), uid,
            jsonb_build_object('sub', uid::text, 'email', nis_list[i] || '@siswa.app'),
            'email', nis_list[i] || '@siswa.app', now(), now(), now());
  END LOOP;

  -- profiles: hapus lama (admin+siswa) lalu insert baru
  DELETE FROM public.profiles WHERE role IN ('admin','siswa');
  INSERT INTO public.profiles (id, role) VALUES (admin_uid, 'admin');
  FOR i IN 1..5 LOOP
    INSERT INTO public.profiles (id, nis, role) VALUES (siswa_uids[i], nis_list[i], 'siswa');
  END LOOP;

  -- siswa master (upsert)
  FOR i IN 1..5 LOOP
    INSERT INTO public.siswa (nis, nama, kelas)
    VALUES (nis_list[i], nama_list[i], kelas_list[i])
    ON CONFLICT (nis) DO UPDATE SET nama=EXCLUDED.nama, kelas=EXCLUDED.kelas;
  END LOOP;
  -- perbaiki token columns (hindari NULL)
  UPDATE auth.users SET
    confirmation_token = COALESCE(confirmation_token, ''),
    recovery_token = COALESCE(recovery_token, ''),
    email_change_token_new = COALESCE(email_change_token_new, ''),
    email_change = COALESCE(email_change, ''),
    email_change_token_current = COALESCE(email_change_token_current, ''),
    phone_change = COALESCE(phone_change, ''),
    phone_change_token = COALESCE(phone_change_token, ''),
    reauthentication_token = COALESCE(reauthentication_token, '')
  WHERE email LIKE '%@admin.app' OR email LIKE '%@siswa.app';

END $$;