# ERD — Aplikasi Pengaduan Sarana Sekolah

```mermaid
erDiagram
  SISWA ||--o{ ASPIRASI : mengajukan
  KATEGORI ||--o{ ASPIRASI : memiliki
  ASPIRASI ||--o{ UMPAN_BALIK : menerima
  AUTH_USERS ||--o{ PROFILES : memiliki
  PROFILES }o--|| SISWA : nis

  SISWA {
    text nis PK
    text nama
    text kelas
    timestamptz created_at
  }
  KATEGORI {
    int id_kategori PK
    text ket_kategori
    timestamptz created_at
  }
  ASPIRASI {
    int id_aspirasi PK
    text nis FK
    int id_kategori FK
    text lokasi
    text keterangan
    text solusi_diharapkan
    text status
    int progress
    timestamptz created_at
    timestamptz updated_at
  }
  UMPAN_BALIK {
    int id PK
    int id_aspirasi FK
    uuid admin_id FK
    text isi
    timestamptz created_at
  }
  PROFILES {
    uuid id PK
    text nis FK
    text role
    timestamptz created_at
  }
```