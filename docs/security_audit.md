# Security Audit — Aplikasi Aspirasi Siswa

Tanggal audit: 2026-11-25
Migrasi: `20261125_security_hardening.sql`, `20261125_security_hardening_part2.sql`

## Temuan & Perbaikan

### 1. Role `anon` bisa mengeksekusi semua fungsi RPC (CRITICAL → FIXED)
Sebelumnya grant default `EXECUTE ... TO PUBLIC` diwarisi role `anon`, sehingga
siapa pun (tanpa login) memanggil RPC seperti `get_aspirasi_by_nis`,
`get_notifikasi`, `verify_siswa` — membaca data siswa lain tanpa otorisasi.

**Perbaikan:**
- Revoke `EXECUTE` dari `PUBLIC` dan `anon` pada semua fungsi `public`.
- Grant ulang hanya ke `authenticated` (dan `service_role` untuk Edge Function).
- Verifikasi: `has_function_privilege('anon', ...)` = `false` untuk semua fungsi.

### 2. RPC tanpa guard otorisasi (CRITICAL → FIXED)
`verify_siswa`, `get_aspirasi_by_nis`, `get_feedback_by_aspirasi`,
`get_bukti_by_aspirasi`, `get_notifikasi`, `mark_notifikasi_read` menerima
parameter NIS dari klien tanpa memverifikasi pemilik.

**Perbaikan:** helper `can_read_nis(p_nis)` (SECURITY DEFINER) — hanya `true`
jika caller adalah admin ATAU NIS pada `profiles` milik `auth.uid()` sama dengan
`p_nis`. Semua RPC di atas kini memanggil guard ini dan melempar exception
`Tidak berwenang...` bila gagal.

### 3. `submit_aspirasi` bisa atas nama NIS siapa pun (HIGH → FIXED)
Klien dapat mengirim aduan atas nama siswa lain. Ditambah rate limit 5 aduan/hari.

**Perbaikan:** guard `can_read_nis(p_nis)` + cek NIS terdaftar + rate limit harian.

### 4. `submit_aspirasi_anon` tanpa login (MEDIUM → FIXED)
Kini wajib `auth.uid() IS NOT NULL` (aduan anonim tetap menyembunyikan NIS di
data, tapi pelakunya harus login).

### 5. `register_siswa_pending` bisa dipanggil client (HIGH → FIXED)
Fungsi ini membuat akun siswa. Kini hanya `service_role` (dipakai Edge Function
`register-student`); `anon` dan `authenticated` dicabut.

### 6. Storage: upload anonim (MEDIUM → FIXED)
Policy `"anon upload bukti"` dihapus; hanya `authenticated` boleh INSERT ke
bucket `bukti-aspirasi`. Tidak ada policy DELETE (klien tidak bisa hapus bukti).

## Keputusan Desain yang Disengaja

- **Bucket `bukti-aspirasi` publik (`public=true`)**: foto bukti kerusakan
  fasilitas (lantai, lampu, dll) bukan data pribadi dan aplikasi menampilkan
  via `getPublicUrl`. Jika kebijakan berubah, set `public=false` dan sediakan
  signed URL.
- **Policy SELECT `anon` pada storage**: diperlukan agar foto tampil sebelum
  login (halaman landing) — konsisten dengan bucket publik.
- **Admin tetap memakai username+password** via RPC dengan guard `is_admin()`
  di dalam fungsi (bukan hanya di klien).

## Matriks Privilege (setelah migrasi)

| Fungsi | anon | authenticated | service_role |
|---|---|---|---|
| `register_siswa_pending` | ✗ | ✗ | ✓ |
| `submit_aspirasi_anon` | ✗ | ✓ (login required) | — |
| RPC baca data pribadi | ✗ | ✓ + guard NIS | — |
| Sisanya | ✗ | ✓ | — |

## Sisa Risiko (diketahui, belum ditangani)

1. Tidak ada rate limit pada login — pertimbangkan Supabase Auth rate limit / CAPTCHA.
2. Tidak ada validasi ukuran/jenis file bukti di sisi server (hanya client).
3. Kunci API anon tertanam di build web (normal untuk Supabase; RLS adalah benteng).
4. Audit log tersedia (`get_audit_log`) tapi belum dipantau otomatis.
