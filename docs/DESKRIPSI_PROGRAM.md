# Deskripsi Program

Aplikasi Pengaduan Sarana Sekolah berbasis Flutter + Supabase. Siswa login menggunakan NIS, mengajukan aduan (kategori, lokasi, keterangan, solusi yang diharapkan). Admin login menggunakan username, melihat semua aduan, menyetujui/menolak, mengubah status dan progress, serta memberikan feedback/solusi. Siswa hanya melihat aduan miliknya beserta status, feedback, dan progress.

Fitur utama:
- Autentikasi berbasis role (siswa/admin) via Supabase Auth (email alias).
- CRUD kategori oleh admin.
- Form aduan siswa.
- Dashboard admin dengan filter (NIS, kategori, rentang tanggal).
- Tracking progress aduan oleh siswa.
- RLS membatasi akses data per role.