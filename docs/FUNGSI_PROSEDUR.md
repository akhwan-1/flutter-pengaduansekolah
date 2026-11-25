# Dokumentasi Fungsi/Prosedur

## AuthRepository
- `signInSiswa(nis, password)`: login siswa via email alias.
- `signInAdmin(username, password)`: login admin via email alias.
- `registerSiswa(...)`: signUp + insert siswa + profiles.
- `getProfile(uid)`, `signOut()`.

## KategoriRepository
- `list()`, `create(ket)`, `update(id, ket)`, `delete(id)`.

## AspirasiRepository
- `create(...)`: insert aduan status Menunggu, progress 0.
- `listBySiswa(nis)`: aduan milik siswa.
- `listAll({nis, idKategori, start, end})`: filter admin.
- `getById(id)`, `updateStatus(id, status, progress)`.

## FeedbackRepository
- `listByAspirasi(id)`, `create(id, isi)`.