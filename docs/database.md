# Database — Pengaduan Sarana Sekolah

Backend: **Supabase** (PostgreSQL + RLS + RPC + Storage + Edge Functions).

## Sumber kebenaran (urut terapan)

| # | File | Isi |
|---|------|-----|
| 1 | `docs/sql_history/database.sql` | Skema dasar: `siswa`, `kategori`, `aspirasi`, `umpan_balik`, `profiles`, storage bucket, RLS awal |
| 2 | `docs/sql_history/phase1.sql` | `aspirasi_bukti`, `notifikasi`, `audit_log` + RLS |
| 3 | `docs/sql_history/phase2.sql` | `penugasan`, `admin_roles` + RLS |
| 4 | `docs/sql_history/rpc_functions.sql` | RPC awal (`verify_siswa`, `get_aspirasi_by_nis`, submit, dsb.) |
| 5 | `docs/sql_history/fix_rls.sql`, `fix_auth.sql`, `fix_null_tokens.sql`, `link_users.sql`, `seed_users.sql` | Perbaikan ad-hoc historis |
| 6 | `supabase/migrations/20261124_hybrid_auth.sql` | **Migrasi aktif terakhir**: approval akun (`account_status`), `is_anonymous`, RPC hybrid auth |
| 7 | `supabase/functions/register-student/index.ts` | Edge Function registrasi siswa server-side |

> `docs/sql_history/` = arsip. Jangan dijalankan ulang kecuali membangun environment baru dari nol.
> Perubahan baru **wajib** sebagai file di `supabase/migrations/` (terurut, satu perubahan).

## Tabel inti

- `profiles` — id (auth uid), nis, role (`siswa`/`admin`/`teknisi`), `account_status` (`pending`/`active`/`disabled`), approved_by/at
- `siswa` — nis, nama, kelas
- `kategori` — id, ket_kategori
- `aspirasi` — id_aspirasi, nis, id_kategori, lokasi, keterangan, status, progress, prioritas, sla_deadline, assigned_to, `is_anonymous`
- `umpan_balik`, `aspirasi_bukti`, `notifikasi`, `audit_log`, `penugasan`, `admin_roles`

## Aturan keamanan (ringkas)

1. Tabel dengan RLS selalu `ENABLE ROW LEVEL SECURITY`.
2. RPC yang mengembalikan data pribadi **tidak** boleh `GRANT ... TO anon`.
3. Storage bucket `bukti-aspirasi` hanya boleh diisi user terautentikasi.
4. Audit setiap perubahan status aduan lewat `audit_log`.

Lihat `docs/security_audit.md` untuk hasil audit RLS/RPC terakhir.
