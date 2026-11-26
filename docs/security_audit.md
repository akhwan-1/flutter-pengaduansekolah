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

## Sisa Risiko — status per 2026-11-25

1. **Rate limit login** — ✅ ditangani (2 lapis): rate limit bawaan Supabase Auth
   (per email/IP, di sisi server) + lockout client-side di `AuthProvider`
   (5 percobaan gagal → kunci 15 menit dengan hitung mundur). CAPTCHA belum
   dipasang — pertimbangkan bila trafik abuse naik.
2. **Validasi file bukti server-side** — ✅ ditangani: trigger
   `validate_bukti_upload` pada `storage.objects` memeriksa ukuran (≤5MB),
   mimetype (JPG/PNG/WebP), struktur path, dan keharusan login, sebelum INSERT.
3. **Kunci API anon di build web** — ✅ diterima sebagai desain (wajar untuk
   Supabase client-side; RLS + revoke EXECUTE anon adalah benteng utama).
   Jangan pernah memakai service_role key di klien.
4. **Monitoring audit log** — ✅ ditangani: RPC `get_recent_audit(limit)`
   (admin only) + widget "Aktivitas Terakhir" di halaman Pengaturan admin
   (20 entri terbaru, bisa dimuat ulang).
