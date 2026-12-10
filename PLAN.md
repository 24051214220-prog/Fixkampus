# Rencana Arsitektur & Implementasi — FixKampus SI UNESA

Dokumen ini merangkum hasil pengecekan environment lokal, arsitektur aplikasi (`backend/` + `mobile/`), skema final database MySQL, aturan bisnis SLA & timeline, daftar endpoint REST API, serta pemetaan 13 layar Figma untuk **FixKampus SI UNESA**.

---

## 1. Hasil Pengecekan Environment Lokal

Pengecekan dilakukan pada `d:\Codinge_Here\Fixkampus` (Windows PowerShell):

| Komponen | Status | Lokasi / Versi | Catatan |
| :--- | :--- | :--- | :--- |
| **PHP** | Tersedia (belum di PATH) | `C:\laragon\bin\php\php-8.3.37-Win32-vs16-x64\php.exe` (`PHP 8.3.37`) | Juga ada `C:\xampp\php\php.exe` |
| **Composer** | Tersedia (belum di PATH) | `C:\laragon\bin\composer` | Jalankan via Laragon Terminal atau tambahkan ke PATH |
| **MySQL** | Tersedia (belum di PATH) | `C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe` (`MySQL 8.4.3`) | Juga ada `C:\xampp\mysql\bin\mysql.exe` |
| **Git** | Tersedia di PATH | `git version 2.55.0.windows.3` | Siap digunakan |
| **Flutter SDK** | **Belum terdeteksi** | Tidak ditemukan di PATH maupun folder standar (`C:\flutter`, `C:\src\flutter`, dll.) | Wajib dipasang/ditambahkan ke PATH sebelum generate & build Flutter |
| **Java JDK & Android SDK** | **Belum terdeteksi** | `java` tidak ditemukan, `%LOCALAPPDATA%\Android\Sdk` tidak ada | Wajib dipasang (JDK 17 + Android Studio/SDK) untuk build `.apk` release |

> **Catatan:** Setup `backend/` (Laravel + MySQL) bisa langsung dijalankan menggunakan PHP/Composer/MySQL dari Laragon, sedangkan setup `mobile/` & build `.apk` membutuhkan instalasi Flutter SDK + Android SDK + JDK 17 terlebih dahulu (atau dijalankan dari mesin/CI yang sudah memiliki Flutter).

---

## 2. Struktur Project & Arsitektur

```text
d:\Codinge_Here\Fixkampus\
├── PRD-FixKampus.pdf
├── PLAN.md
├── backend/                 # Laravel REST API + Sanctum + MySQL
│   ├── app/
│   │   ├── Http/Controllers/Api/
│   │   ├── Http/Middleware/RoleMiddleware.php
│   │   ├── Models/          # User, Room, Facility, Report, ReportLog
│   │   └── Services/        # SlaService, ReportWorkflowService
│   ├── database/
│   │   ├── migrations/
│   │   └── seeders/         # Adaptasi fixkampus_db.sql + PRD
│   ├── routes/api.php
│   └── storage/app/public/reports/
└── mobile/                  # Flutter (Dart) — Android APK target
    ├── lib/
    │   ├── config/
    │   │   └── api_config.dart   # Sentralisasi API_BASE_URL (--dart-define & default)
    │   ├── core/            # Theme (warna & tipografi Figma), HTTP client, storage token
    │   ├── models/          # User, Room, Facility, Report, ReportLog
    │   ├── services/        # AuthService, FacilityService, ReportService, AdminService
    │   ├── providers/       # State management (Auth, Reports, Facilities)
    │   └── screens/         # 13 layar sesuai Figma Design
    └── pubspec.yaml         # mobile_scanner, image_picker, http, qr_flutter, shared_preferences
```

### Konfigurasi `API_BASE_URL` di Flutter
Agar mudah berpindah antara **IP LAN lokal** (saat development/testing HP fisik ke Laragon) dan **URL server/tunnel** (saat build `.apk` release), seluruh endpoint akan membaca satu file konstanta `lib/config/api_config.dart`:
- Mendukung override via `--dart-define=API_BASE_URL=https://api.domain.com/api` saat `flutter build apk --release`.
- Memiliki nilai default fallback untuk development lokal (misal `http://192.168.1.x:8000/api`), plus helper `storageUrl(String path)` untuk menampilkan foto laporan dari `storage/`.

---

## 3. Skema Final Database (MySQL)

Skema ini mengadaptasi struktur `fixkampus_db.sql` (GitHub) dan `PRD-FixKampus.pdf` dengan penyesuaian final (2 role tanpa akun teknisi terpisah, tabel `rooms`, kolom SLA, `reopen_note`, serta tabel `report_logs`).

### A. `users`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED PK` | Auto increment |
| `name` | `VARCHAR(100)` | Nama lengkap |
| `username` | `VARCHAR(50) UNIQUE` | NIM (mahasiswa) atau username (admin) |
| `password` | `VARCHAR(255)` | Hash bcrypt (`Hash::make`) |
| `role` | `ENUM('mahasiswa', 'admin')` | Default `'mahasiswa'` |
| `created_at`, `updated_at` | `TIMESTAMP` | Laravel timestamps |

### B. `rooms`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED PK` | Auto increment |
| `floor` | `VARCHAR(50)` | Contoh: `"1st Floor"`, `"2nd Floor"` |
| `room_number` | `VARCHAR(50)` | Contoh: `"Room 10.01.01"`, `"Lab SI"` |
| `name` | `VARCHAR(100)` | Contoh: `"Lab Sistem Informasi"` |
| `created_at`, `updated_at` | `TIMESTAMP` | Laravel timestamps |

### C. `facilities`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED PK` | Auto increment |
| `room_id` | `BIGINT UNSIGNED FK` | Relasi ke `rooms.id` (`ON DELETE CASCADE`) |
| `name` | `VARCHAR(100)` | Contoh: `"AC"`, `"LED TV"`, `"Proyektor"`, `"PC 01"` |
| `category` | `VARCHAR(50)` | Contoh: `"Elektronik"`, `"Komputer"`, `"Furnitur"` |
| `qr_code` | `VARCHAR(50) UNIQUE` | Kode unik, contoh: `FIX-SI-100101-AC01` |
| `status` | `ENUM('active', 'inactive')` | Default `'active'` |
| `created_at`, `updated_at` | `TIMESTAMP` | Laravel timestamps |

### D. `reports`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED PK` | Auto increment |
| `user_id` | `BIGINT UNSIGNED FK` | Mahasiswa pelapor (`users.id`, `ON DELETE CASCADE`) |
| `facility_id` | `BIGINT UNSIGNED FK` | Fasilitas (`facilities.id`, `ON DELETE CASCADE`) |
| `photo_path` | `VARCHAR(255)` | Path file gambar bukti kerusakan |
| `description` | `TEXT` | Deskripsi kerusakan |
| `priority` | `ENUM('low', 'medium', 'high')` | Default `'medium'` |
| `status` | `ENUM('pending', 'verified', 'in_progress', 'done', 'confirmed', 'reopened')` | Default `'pending'` |
| `technician_name` | `VARCHAR(100) NULL` | Diisi manual oleh Admin saat assign |
| `reopen_note` | `TEXT NULL` | Wajib diisi mahasiswa saat klik `"Masih Rusak"` |
| `sla_deadline` | `DATETIME NULL` | Otomatis dihitung saat submit berdasarkan `priority` |
| `sla_breached` | `BOOLEAN` | Default `false` |
| `created_at`, `updated_at` | `TIMESTAMP` | Laravel timestamps |

### E. `report_logs`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED PK` | Auto increment |
| `report_id` | `BIGINT UNSIGNED FK` | Relasi ke `reports.id` (`ON DELETE CASCADE`) |
| `status` | `VARCHAR(30)` | Status pada tahap tersebut |
| `note` | `TEXT NULL` | Catatan aksi (misal nama teknisi, alasan reopen, dll.) |
| `changed_by` | `BIGINT UNSIGNED FK` | Aktor pengubah (`users.id`, `ON DELETE CASCADE`) |
| `created_at` | `TIMESTAMP` | Waktu perubahan status untuk Timeline UI |

### Data Seeder Awal (Adaptasi `fixkampus_db.sql` + PRD)
- **Users:**
  - Mahasiswa: `Reza Mortasefi` | `username: 24051214220` | `password: reza123` | `role: mahasiswa`
  - Admin: `Budi Santoso` | `username: admin` | `password: admin123` | `role: admin`
- **Rooms & Facilities:**
  - `1st Floor` → `Room 10.01.01`: `AC` (`FIX-SI-100101-AC01`), `LED TV` (`FIX-SI-100101-TV01`)
  - `1st Floor` → `Room 10.01.02`: `Proyektor` (`FIX-SI-100102-PROY01`)
  - `2nd Floor` → `Lab SI`: `PC 01` (`FIX-SI-LABSI-PC01`), `Kursi` (`FIX-SI-LABSI-KURSI01`)
  - Plus contoh fasilitas dari `fixkampus_db.sql` bila diperlukan (`Lab Komputer 1` / `Ruang 2.1`).

---

## 4. Aturan Bisnis SLA & Alur Status

1. **Perhitungan SLA Otomatis:**
   - `high` → `created_at + 24 jam`
   - `medium` → `created_at + 48 jam`
   - `low` → `created_at + 72 jam`
   - Timer berjalan sejak laporan dibuat (`pending`), dan **berhenti** saat status mencapai `done` atau `confirmed`.
   - Saat status belum `done`/`confirmed` dan `now() > sla_deadline`, sistem menandai `sla_breached = true` (dicek otomatis saat query/update status di `SlaService` sehingga tidak bergantung penuh pada cron eksternal).
2. **Transisi Status & Pencatatan `report_logs`:**
   - Mahasiswa submit laporan → `pending` (log: `"Laporan dibuat"`).
   - Admin klik Verify → `verified` (log: `"Laporan diverifikasi oleh Admin"`).
   - Admin assign teknisi (`technician_name`) → `in_progress` (log: `"Ditugaskan ke <technician_name>"`).
   - Admin tandai selesai → `done` (log: `"Perbaikan selesai, menunggu konfirmasi pelapor"`).
   - Mahasiswa klik **Konfirmasi Selesai** → `confirmed` (log: `"Dikonfirmasi selesai oleh pelapor"`).
   - Mahasiswa klik **Masih Rusak** (wajib `reopen_note`) → `reopened` (log: `"Dibuka kembali: <reopen_note>"`).
   - Admin menangani laporan `reopened` → langsung ubah ke `in_progress` (bisa memperbarui/mempertahankan `technician_name`) lalu ke `done`.

---

## 5. Daftar Endpoint REST API (Laravel Sanctum)

Base prefix: `/api`. Autentikasi menggunakan header `Authorization: Bearer <token>`.

### Autentikasi & Profil
| Method | Endpoint | Akses | Deskripsi |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/login` | Public | Login dengan `username` (NIM/username) & `password`; mengembalikan `token` + objek `user`. |
| `POST` | `/api/logout` | Auth | Menghapus token aktif Sanctum. |
| `GET` | `/api/me` | Auth | Mengambil profil user yang sedang login. |

### Fasilitas & Validasi QR
| Method | Endpoint | Akses | Deskripsi |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/facilities/scan/{qr_code}` | Auth | Validasi QR Code; mengembalikan detail fasilitas + ruangan jika `active`, atau `404` (`"QR Code tidak dikenali"`). |
| `GET` | `/api/rooms` | Auth | Daftar ruangan (beserta jumlah fasilitas). |
| `POST` | `/api/rooms` | Admin | Tambah lantai & ruangan baru. |
| `PUT` | `/api/rooms/{id}` | Admin | Edit data ruangan. |
| `DELETE` | `/api/rooms/{id}` | Admin | Hapus ruangan. |
| `GET` | `/api/facilities` | Auth | Daftar fasilitas (filter opsional `room_id`, `status`, `search`). |
| `POST` | `/api/facilities` | Admin | Tambah fasilitas baru + auto-generate `qr_code` unik jika tidak diisi manual. |
| `PUT` | `/api/facilities/{id}` | Admin | Edit fasilitas / ubah status `active`/`inactive`. |
| `DELETE` | `/api/facilities/{id}` | Admin | Hapus fasilitas. |

### Laporan & Workflow SLA
| Method | Endpoint | Akses | Deskripsi |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/reports` | Auth | Mahasiswa: hanya laporan miliknya. Admin: semua laporan (filter `status`, `priority`, `sla_breached`, `search`). |
| `POST` | `/api/reports` | Mahasiswa | Multipart form (`facility_id`, `description`, `priority`, `photo` wajib). Auto-set `pending`, `sla_deadline`, dan tulis `report_logs`. |
| `GET` | `/api/reports/{id}` | Auth | Detail laporan + relasi `facility.room`, `user`, `logs` (urut kronologis untuk Timeline UI), serta sisa waktu SLA. |
| `POST` | `/api/reports/{id}/verify` | Admin | Ubah status `pending` → `verified` + catat `report_logs`. |
| `POST` | `/api/reports/{id}/assign` | Admin | Input `technician_name` (wajib); ubah status `verified` atau `reopened` → `in_progress` + catat `report_logs`. |
| `POST` | `/api/reports/{id}/done` | Admin | Ubah status `in_progress` → `done` (hentikan timer SLA) + catat `report_logs`. |
| `POST` | `/api/reports/{id}/confirm` | Mahasiswa | Pemilik laporan konfirmasi `done` → `confirmed` + catat `report_logs`. |
| `POST` | `/api/reports/{id}/reopen` | Mahasiswa | Pemilik laporan buka kembali `done` → `reopened` (wajib `reopen_note`) + catat `report_logs`. |

### Dashboard Admin
| Method | Endpoint | Akses | Deskripsi |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/admin/dashboard` | Admin | Statistik ringkas: total laporan, jumlah per status (`pending`, `in_progress`, `done`, `confirmed`, `reopened`), jumlah `sla_breached`, dan laporan terbaru. |

---

## 6. Pemetaan 13 Layar Flutter (Acuan Figma Design)

| No | Layar Figma | Role | Fungsi Utama |
| :--- | :--- | :--- | :--- |
| 1 | **Splash Screen** | Semua | Cek token tersimpan (`GET /api/me`), arahkan ke Login / Home Mahasiswa / Dashboard Admin |
| 2 | **Login Screen** | Semua | Input NIM/Username & Password (`POST /api/login`) |
| 3 | **Home Mahasiswa** | Mahasiswa | Ringkasan jumlah laporan pribadi, shortcut Scan QR, daftar laporan terbaru |
| 4 | **Scan QR Screen** | Mahasiswa | Kamera `mobile_scanner` → validasi `GET /api/facilities/scan/{qr_code}` |
| 5 | **Form Laporan** | Mahasiswa | Auto-fill Ruangan & Fasilitas, upload foto (`image_picker`), deskripsi, prioritas (`low`/`medium`/`high`) |
| 6 | **Detail Laporan** | Mahasiswa | Foto bukti, status badge, countdown/indikator SLA, timeline `report_logs`, tombol **Konfirmasi Selesai** / **Masih Rusak** (modal input `reopen_note`) |
| 7 | **Riwayat Laporan** | Mahasiswa | Daftar seluruh laporan milik mahasiswa dengan filter status |
| 8 | **Profil Mahasiswa** | Mahasiswa | Info akun (Nama, NIM, Role) & tombol Logout |
| 9 | **Dashboard Admin** | Admin | Kartu statistik (Total, In Progress, SLA Breached, Selesai) & ringkasan laporan |
| 10 | **List Semua Laporan** | Admin | Daftar semua laporan dengan filter status, prioritas, dan indikator SLA |
| 11 | **Detail Laporan Admin** | Admin | Tombol aksi kontekstual: **Verify Report**, input `technician_name` + **Assign**, **Tandai Done**, serta timeline `report_logs` |
| 12 | **Kelola Fasilitas & QR** | Admin | CRUD Lantai/Ruangan & Fasilitas, preview/generate QR Code (`qr_flutter`) |
| 13 | **Profil Admin** | Admin | Info akun Admin Prodi & tombol Logout |
