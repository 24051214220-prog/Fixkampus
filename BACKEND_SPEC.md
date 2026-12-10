# BACKEND_SPEC.md — FixKampus SI UNESA (Laravel REST API + MySQL)

Spesifikasi teknis final backend di `d:\Codinge_Here\Fixkampus\backend`.

---

## 1. Environment & Fallback Path Binary (Windows / Laragon)

Jika `php`, `composer`, atau `mysql` tidak terdaftar di System PATH global, jalankan perintah berikut di awal sesi PowerShell:

```powershell
$env:Path = "C:\laragon\bin\php\php-8.3.37-Win32-vs16-x64;C:\laragon\bin\composer;C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin;" + $env:Path
```

- **PHP:** `C:\laragon\bin\php\php-8.3.37-Win32-vs16-x64\php.exe` (PHP 8.3.37)
- **Composer:** `C:\laragon\bin\composer\composer.bat` (atau `php C:\laragon\bin\composer\composer.phar`)
- **MySQL:** `C:\laragon\bin\mysql\mysql-8.4.3-winx64\bin\mysql.exe` (MySQL 8.4.3)
- **Stack:** Laravel 11/12, Laravel Sanctum (`laravel/sanctum`), MySQL database `fixkampus_db`.
- **Storage publik:** Jalankan `php artisan storage:link` agar foto laporan di `storage/app/public/reports/` dapat diakses via `/storage/reports/<filename>`.
- **Timezone:** `APP_TIMEZONE=Asia/Jakarta` di `.env` dan `config/app.php`.

---

## 2. Skema Final Database MySQL (Laravel Migrations)

### 2.1 Tabel `users`
| Kolom | Tipe | Constraint / Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | |
| `name` | `VARCHAR(100)` | `NOT NULL` | Nama lengkap |
| `username` | `VARCHAR(50)` | `UNIQUE, NOT NULL` | NIM (mahasiswa) / username (admin) |
| `password` | `VARCHAR(255)` | `NOT NULL` | Bcrypt hash |
| `role` | `ENUM('mahasiswa','admin')` | `DEFAULT 'mahasiswa'` | Hanya 2 role |
| `created_at` | `TIMESTAMP` | `NULL` | |
| `updated_at` | `TIMESTAMP` | `NULL` | |

> Juga sertakan migrasi standar `personal_access_tokens` dari Laravel Sanctum.

### 2.2 Tabel `rooms`
| Kolom | Tipe | Constraint / Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | |
| `floor` | `VARCHAR(50)` | `NOT NULL` | Contoh: `1st Floor`, `2nd Floor` |
| `room_number` | `VARCHAR(50)` | `NOT NULL` | Contoh: `Room 10.01.01`, `Lab SI` |
| `name` | `VARCHAR(100)` | `NOT NULL` | Contoh: `Lab Sistem Informasi` |
| `created_at` | `TIMESTAMP` | `NULL` | |
| `updated_at` | `TIMESTAMP` | `NULL` | |

### 2.3 Tabel `facilities`
| Kolom | Tipe | Constraint / Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | |
| `room_id` | `BIGINT UNSIGNED` | `FK -> rooms(id) ON DELETE CASCADE` | Index |
| `name` | `VARCHAR(100)` | `NOT NULL` | Contoh: `AC`, `LED TV`, `Proyektor` |
| `category` | `VARCHAR(50)` | `NOT NULL, DEFAULT 'Umum'` | Contoh: `Elektronik`, `Komputer`, `Furnitur` |
| `qr_code` | `VARCHAR(50)` | `UNIQUE, NOT NULL` | Contoh: `FIX-SI-100101-AC01` |
| `status` | `ENUM('active','inactive')` | `DEFAULT 'active'` | |
| `created_at` | `TIMESTAMP` | `NULL` | |
| `updated_at` | `TIMESTAMP` | `NULL` | |

### 2.4 Tabel `reports`
| Kolom | Tipe | Constraint / Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | |
| `user_id` | `BIGINT UNSIGNED` | `FK -> users(id) ON DELETE CASCADE` | Pelapor (mahasiswa) |
| `facility_id` | `BIGINT UNSIGNED` | `FK -> facilities(id) ON DELETE CASCADE` | Fasilitas yang dilaporkan |
| `photo_path` | `VARCHAR(255)` | `NULL` | Relative path di disk `public`, misal `reports/abc.jpg` |
| `description` | `TEXT` | `NOT NULL` | Deskripsi kerusakan |
| `priority` | `ENUM('low','medium','high')` | `DEFAULT 'medium'` | Penentu durasi SLA |
| `status` | `ENUM('pending','verified','in_progress','done','confirmed','reopened')` | `DEFAULT 'pending'` | Index |
| `technician_name` | `VARCHAR(100)` | `NULL` | Input manual Admin saat assign |
| `reopen_note` | `TEXT` | `NULL` | Wajib diisi Mahasiswa saat reopen |
| `sla_deadline` | `DATETIME` | `NULL` | `created_at + 24/48/72 jam` |
| `sla_stopped_at` | `DATETIME` | `NULL` | Diisi `now()` saat status menjadi `done` |
| `sla_breached` | `BOOLEAN` | `DEFAULT false` | Dikunci saat `done` (`now() > sla_deadline`) |
| `created_at` | `TIMESTAMP` | `NULL` | |
| `updated_at` | `TIMESTAMP` | `NULL` | |

### 2.5 Tabel `report_logs`
| Kolom | Tipe | Constraint / Default | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `BIGINT UNSIGNED` | `PK, AUTO_INCREMENT` | |
| `report_id` | `BIGINT UNSIGNED` | `FK -> reports(id) ON DELETE CASCADE` | Index |
| `status` | `VARCHAR(30)` | `NOT NULL` | Status hasil transisi |
| `note` | `TEXT` | `NULL` | Keterangan aksi / nama teknisi / `reopen_note` |
| `changed_by` | `BIGINT UNSIGNED` | `FK -> users(id) ON DELETE CASCADE` | User aktor |
| `created_at` | `TIMESTAMP` | `USE CURRENT_TIMESTAMP` | Tanpa `updated_at` |

---

## 3. Aturan Bisnis SLA & State Machine

### 3.1 Perhitungan SLA (`SlaService`)
- Saat `POST /api/reports`:
  - `high` → `sla_deadline = created_at + 24 jam`
  - `medium` → `sla_deadline = created_at + 48 jam`
  - `low` → `sla_deadline = created_at + 72 jam`
  - `sla_stopped_at = null`, `sla_breached = false`.
- Saat `POST /api/reports/{id}/done`:
  - `sla_stopped_at = now()`
  - `sla_breached = $report->sla_breached || now()->gt($report->sla_deadline)` (terkunci).
- Saat `POST /api/reports/{id}/reopen`:
  - `sla_stopped_at = null` (timer lanjut berjalan hingga `done` berikutnya; jika `sla_breached` sudah `true`, tetap `true`).
- Evaluasi dinamis pada response API (Model accessor / Resource `is_sla_breached` & `sla_remaining_seconds`):
  - Jika `status` adalah `done` atau `confirmed` (atau `sla_stopped_at !== null`): gunakan `sla_breached` tersimpan dan `sla_remaining_seconds = 0` (timer berhenti).
  - Selain itu: jika `now()->gt($sla_deadline)`, sync `sla_breached = true` ke DB dan kembalikan `sla_remaining_seconds = 0`; jika belum, kembalikan `max(0, now()->diffInSeconds($sla_deadline, false))`.

### 3.2 Matriks Transisi Status Valid
| Aksi | Endpoint | Role | Status Asal Valid | Status Tujuan | Efek `report_logs.note` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Submit | `POST /api/reports` | `mahasiswa` | *(baru)* | `pending` | `"Laporan dibuat oleh pelapor"` |
| Verify | `POST /api/reports/{id}/verify` | `admin` | `pending` | `verified` | `"Laporan diverifikasi oleh Admin"` |
| Assign | `POST /api/reports/{id}/assign` | `admin` | `verified`, `reopened` | `in_progress` | `"Ditugaskan ke teknisi: {technician_name}"` |
| Done | `POST /api/reports/{id}/done` | `admin` | `in_progress` | `done` | `"Perbaikan selesai, menunggu konfirmasi pelapor"` |
| Confirm | `POST /api/reports/{id}/confirm` | `mahasiswa` (pemilik) | `done` | `confirmed` | `"Perbaikan dikonfirmasi selesai oleh pelapor"` |
| Reopen | `POST /api/reports/{id}/reopen` | `mahasiswa` (pemilik) | `done` | `reopened` | `"Masih rusak: {reopen_note}"` |

Transisi di luar matriks mengembalikan HTTP `422 Unprocessable Entity`.

---

## 4. Spesifikasi Seeder (`DatabaseSeeder`)

### 4.1 Akun Dummy
| Name | Username | Password (Plain) | Role |
| :--- | :--- | :--- | :--- |
| `Reza Mortasefi` | `24051214220` | `reza123` | `mahasiswa` |
| `Budi Santoso` | `admin` | `admin123` | `admin` |

### 4.2 Data Ruangan & Fasilitas (Gabungan PRD + `fixkampus_db.sql`)
| Floor | Room Number | Room Name | Facility Name | Category | QR Code |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `1st Floor` | `Room 10.01.01` | `Ruang Kuliah 10.01.01` | `AC` | `Elektronik` | `FIX-SI-100101-AC01` |
| `1st Floor` | `Room 10.01.01` | `Ruang Kuliah 10.01.01` | `LED TV` | `Elektronik` | `FIX-SI-100101-TV01` |
| `1st Floor` | `Room 10.01.02` | `Ruang Kuliah 10.01.02` | `Proyektor` | `Elektronik` | `FIX-SI-100102-PROY01` |
| `1st Floor` | `Room 10.03.05` | `Ruang Kuliah 10.03.05` | `LED TV` | `Elektronik` | `FIX-SI-RK1003-TV01` |
| `2nd Floor` | `Lab SI` | `Lab Sistem Informasi` | `PC 01` | `Komputer` | `FIX-SI-LABSI-PC01` |
| `2nd Floor` | `Lab SI` | `Lab Sistem Informasi` | `Kursi` | `Furnitur` | `FIX-SI-LABSI-KURSI01` |
| `2nd Floor` | `Lab Komputer 1` | `Lab Komputer 1` | `PC 05` | `Komputer` | `FIX-SI-LAB1-PC05` |
| `2nd Floor` | `Ruang 2.1` | `Ruang 2.1` | `Proyektor` | `Elektronik` | `FIX-SI-RK21-PROY01` |

### 4.3 Sample Report Awal
- 1 laporan milik `Reza Mortasefi` pada fasilitas `FIX-SI-RK1003-TV01` (`LED TV - Room 10.03.05`), `priority: "medium"`, `status: "pending"`, `description: "Layar LED TV berkedip dan tidak ada suara sama sekali."`, `sla_deadline = now() + 48 jam`, beserta 1 baris `report_logs`.

---

## 5. Kontrak Lengkap REST API

### Standar Header & Error Format
- **Request Header:** `Accept: application/json` (+ `Authorization: Bearer <token>` untuk endpoint terproteksi; `Content-Type: multipart/form-data` khusus `POST /api/reports`).
- **401 Unauthenticated:**
```json
{ "message": "Unauthenticated." }
```
- **403 Forbidden (Role mismatch / bukan pemilik laporan):**
```json
{ "message": "Anda tidak memiliki akses untuk tindakan ini." }
```
- **404 Not Found:**
```json
{ "message": "Data tidak ditemukan." }
```
- **422 Validation / Business Logic Error:**
```json
{
  "message": "The given data was invalid.",
  "errors": { "field_name": ["Pesan error."] }
}
```

---

### 5.1 Auth Endpoints

#### `POST /api/login` (Public)
- **Validasi:** `username` (`required|string`), `password` (`required|string`).
- **Response `200 OK`:**
```json
{
  "message": "Login berhasil.",
  "token": "1|laravel_sanctum_token_string",
  "user": {
    "id": 1,
    "name": "Reza Mortasefi",
    "username": "24051214220",
    "role": "mahasiswa"
  }
}
```
- **Response `401 Unauthorized`:**
```json
{ "message": "NIM/Username atau password salah." }
```

#### `POST /api/logout` (Auth)
- **Response `200 OK`:** `{ "message": "Logout berhasil." }`

#### `GET /api/me` (Auth)
- **Response `200 OK`:**
```json
{
  "user": {
    "id": 1,
    "name": "Reza Mortasefi",
    "username": "24051214220",
    "role": "mahasiswa"
  }
}
```

---

### 5.2 QR Validation & Master Data Endpoints

#### `GET /api/facilities/scan/{qr_code}` (Auth)
- Mencari `facilities` dengan `qr_code` exact match (trim) dan `status = 'active'`, eager load `room`.
- **Response `200 OK`:**
```json
{
  "data": {
    "id": 1,
    "room_id": 1,
    "name": "AC",
    "category": "Elektronik",
    "qr_code": "FIX-SI-100101-AC01",
    "status": "active",
    "room": {
      "id": 1,
      "floor": "1st Floor",
      "room_number": "Room 10.01.01",
      "name": "Ruang Kuliah 10.01.01"
    }
  }
}
```
- **Response `404 Not Found`:**
```json
{ "message": "QR Code tidak dikenali." }
```

#### `GET /api/rooms` (Auth)
- Mengembalikan daftar semua ruangan (`withCount('facilities')`), urut `floor`, `room_number`.
- **Response `200 OK`:** `{ "data": [ { "id": 1, "floor": "1st Floor", "room_number": "Room 10.01.01", "name": "Ruang Kuliah 10.01.01", "facilities_count": 2 } ] }`

#### `POST /api/rooms` (Admin) | `PUT /api/rooms/{id}` (Admin)
- **Validasi:** `floor` (`required|string|max:50`), `room_number` (`required|string|max:50`), `name` (`required|string|max:100`).
- **Response `201 Created` / `200 OK`:** `{ "message": "Ruangan berhasil disimpan.", "data": { ... } }`

#### `DELETE /api/rooms/{id}` (Admin)
- **Response `200 OK`:** `{ "message": "Ruangan berhasil dihapus." }`

#### `GET /api/facilities` (Auth)
- **Query Params opsional:** `room_id`, `status` (`active|inactive`), `search` (cari `name` atau `qr_code`).
- **Response `200 OK`:** `{ "data": [ { "id": 1, "room_id": 1, "name": "AC", "category": "Elektronik", "qr_code": "FIX-SI-100101-AC01", "status": "active", "room": { ... } } ] }`

#### `POST /api/facilities` (Admin)
- **Validasi:** `room_id` (`required|exists:rooms,id`), `name` (`required|string|max:100`), `category` (`nullable|string|max:50`), `qr_code` (`nullable|string|max:50|unique:facilities,qr_code`), `status` (`nullable|in:active,inactive`).
- Jika `qr_code` kosong, auto-generate format unik: `FIX-SI-{SLUG_ROOM}-{SLUG_NAME}{2_DIGIT_SEQ}` (uppercase alphanumeric).
- **Response `201 Created`:** `{ "message": "Fasilitas berhasil ditambahkan.", "data": { ... } }`

#### `PUT /api/facilities/{id}` (Admin)
- **Validasi:** sama seperti POST, dengan `unique:facilities,qr_code,{id}`.
- **Response `200 OK`:** `{ "message": "Fasilitas berhasil diperbarui.", "data": { ... } }`

#### `DELETE /api/facilities/{id}` (Admin)
- **Response `200 OK`:** `{ "message": "Fasilitas berhasil dihapus." }`

---

### 5.3 Reports & Workflow Endpoints

#### Struktur Objek Report Standar (JSON)
```json
{
  "id": 1,
  "user_id": 1,
  "facility_id": 4,
  "photo_path": "reports/1733800000_tv.jpg",
  "description": "Layar LED TV berkedip.",
  "priority": "medium",
  "status": "in_progress",
  "technician_name": "Pak Budi - Teknisi Gedung",
  "reopen_note": null,
  "sla_deadline": "2026-12-12T09:00:00+07:00",
  "sla_stopped_at": null,
  "sla_breached": false,
  "sla_remaining_seconds": 142500,
  "created_at": "2026-12-10T09:00:00+07:00",
  "updated_at": "2026-12-10T10:15:00+07:00",
  "user": { "id": 1, "name": "Reza Mortasefi", "username": "24051214220" },
  "facility": {
    "id": 4,
    "name": "LED TV",
    "category": "Elektronik",
    "qr_code": "FIX-SI-RK1003-TV01",
    "room": { "id": 3, "floor": "1st Floor", "room_number": "Room 10.03.05", "name": "Ruang Kuliah 10.03.05" }
  }
}
```

#### `GET /api/reports` (Auth)
- **Scope:** Mahasiswa otomatis hanya melihat `where('user_id', auth()->id())`. Admin melihat semua laporan.
- **Query Params opsional:** `status`, `priority`, `sla_breached` (`1|0`), `search` (cari deskripsi, nama fasilitas, ruangan, atau pelapor).
- **Order:** `created_at DESC`.
- **Response `200 OK`:** `{ "data": [ /* array of Report */ ] }`

#### `POST /api/reports` (Mahasiswa)
- **Content-Type:** `multipart/form-data`
- **Validasi:**
  - `facility_id`: `required|exists:facilities,id` (harus `status = active`)
  - `description`: `required|string|min:5`
  - `priority`: `required|in:low,medium,high`
  - `photo`: `required|image|mimes:jpg,jpeg,png,webp|max:5120` (maks 5 MB)
- **Side Effects:** Simpan foto ke `storage/app/public/reports/`, set `status = pending`, hitung `sla_deadline`, insert 1 baris `report_logs`.
- **Response `201 Created`:** `{ "message": "Laporan berhasil dikirim.", "data": { /* Report + logs */ } }`

#### `GET /api/reports/{id}` (Auth)
- Mahasiswa hanya boleh membuka laporan miliknya (`403` jika milik orang lain). Admin boleh membuka semua.
- Eager load `user`, `facility.room`, `logs.changer` (urut `logs.created_at ASC`).
- **Response `200 OK`:** `{ "data": { /* Report + "logs": [ { "id": 1, "status": "pending", "note": "...", "changed_by": { "id": 1, "name": "Reza Mortasefi", "role": "mahasiswa" }, "created_at": "..." } ] */ } }`

#### `POST /api/reports/{id}/verify` (Admin)
- **Syarat:** `status === 'pending'` (selain itu `422`).
- **Response `200 OK`:** `{ "message": "Laporan berhasil diverifikasi.", "data": { /* Report + logs */ } }`

#### `POST /api/reports/{id}/assign` (Admin)
- **Syarat:** `in_array($status, ['verified', 'reopened'])` (selain itu `422`).
- **Validasi:** `technician_name` (`required|string|min:2|max:100`).
- **Response `200 OK`:** `{ "message": "Teknisi berhasil ditugaskan.", "data": { /* Report + logs */ } }`

#### `POST /api/reports/{id}/done` (Admin)
- **Syarat:** `status === 'in_progress'` (selain itu `422`).
- **Side Effects:** Set `status = done`, `sla_stopped_at = now()`, kunci `sla_breached = $report->sla_breached || now()->gt($report->sla_deadline)`, catat `report_logs`.
- **Response `200 OK`:** `{ "message": "Laporan ditandai selesai.", "data": { /* Report + logs */ } }`

#### `POST /api/reports/{id}/confirm` (Mahasiswa pemilik)
- **Syarat:** `report.user_id === auth()->id()` (`403` jika bukan) dan `status === 'done'` (`422` jika bukan).
- **Response `200 OK`:** `{ "message": "Laporan dikonfirmasi selesai.", "data": { /* Report + logs */ } }`

#### `POST /api/reports/{id}/reopen` (Mahasiswa pemilik)
- **Syarat:** `report.user_id === auth()->id()` (`403` jika bukan) dan `status === 'done'` (`422` jika bukan).
- **Validasi:** `reopen_note` (`required|string|min:5|max:500`).
- **Side Effects:** Set `status = reopened`, simpan `reopen_note`, set `sla_stopped_at = null`, catat `report_logs`.
- **Response `200 OK`:** `{ "message": "Laporan dibuka kembali.", "data": { /* Report + logs */ } }`

---

### 5.4 Admin Dashboard Endpoint

#### `GET /api/admin/dashboard` (Admin)
- Sebelum menghitung statistik, sinkronkan `sla_breached = true` untuk laporan aktif (`NOT IN ('done','confirmed')`) yang sudah melewati `sla_deadline`.
- **Response `200 OK`:**
```json
{
  "stats": {
    "total": 12,
    "pending": 2,
    "verified": 1,
    "in_progress": 3,
    "done": 2,
    "confirmed": 3,
    "reopened": 1,
    "sla_breached": 1,
    "sla_on_time_rate": 91.7
  },
  "recent_reports": [ /* 5 laporan terbaru */ ]
}
```
