# TASKS.md — Checklist Eksekusi FixKampus SI UNESA

Ikuti urutan fase secara berurutan. Setiap item harus diverifikasi sebelum lanjut ke fase berikutnya.

---

## Fase 1: Setup & Verifikasi Backend Laravel + MySQL + API Testing

- [x] Aktifkan binary Laragon di sesi terminal (`PHP 8.3.37`, `Composer`, `MySQL 8.4.3`) bila belum ada di PATH global.
- [x] Inisialisasi project Laravel di `d:\Codinge_Here\Fixkampus\backend` dan install `laravel/sanctum`.
- [x] Konfigurasi `.env` (`DB_CONNECTION=mysql`, `DB_DATABASE=fixkampus_db`, `APP_TIMEZONE=Asia/Jakarta`) dan buat database `fixkampus_db` di MySQL.
- [x] Buat seluruh Laravel Migrations sesuai `BACKEND_SPEC.md`:
  - [x] `users` (`username` unique, `role` enum `mahasiswa|admin`)
  - [x] `rooms` (`floor`, `room_number`, `name`)
  - [x] `facilities` (`room_id`, `name`, `category`, `qr_code` unique, `status`)
  - [x] `reports` (termasuk `technician_name`, `reopen_note`, `sla_deadline`, `sla_stopped_at`, `sla_breached`)
  - [x] `report_logs` (`report_id`, `status`, `note`, `changed_by`, `created_at`)
- [x] Buat Eloquent Models (`User`, `Room`, `Facility`, `Report`, `ReportLog`) beserta relasi dan cast datetime/boolean.
- [x] Buat `DatabaseSeeder` (akun `24051214220`/`reza123`, `admin`/`admin123`, seluruh data ruangan & fasilitas QR dari `PRD-FixKampus.pdf` + `fixkampus_db.sql`, serta 1 sample report + log).
- [x] Jalankan `php artisan migrate:fresh --seed` dan `php artisan storage:link`.
- [x] Buat `RoleMiddleware` (`role:admin`, `role:mahasiswa`), `SlaService` (perhitungan 24/48/72 jam, penguncian `sla_stopped_at` & `sla_breached` saat `done`, resume saat `reopen`), dan `ReportWorkflowService` (validasi state machine + pencatatan otomatis `report_logs`).
- [x] Implementasikan seluruh Controller & route di `routes/api.php`:
  - [x] Auth: `POST /api/login`, `POST /api/logout`, `GET /api/me`
  - [x] QR & Master Data: `GET /api/facilities/scan/{qr_code}`, CRUD `/api/rooms`, CRUD `/api/facilities` (termasuk auto-generate `qr_code`)
  - [x] Reports & Workflow: `GET/POST /api/reports`, `GET /api/reports/{id}`, `verify`, `assign`, `done`, `confirm`, `reopen`
  - [x] Dashboard Admin: `GET /api/admin/dashboard`
- [x] Verifikasi end-to-end API (via `php artisan test` / feature test atau skrip HTTP test):
  - [x] Login mahasiswa & admin, error `401` password salah, proteksi `403` lintas role
  - [x] Scan QR valid (`200`) & palsu (`404`)
  - [x] Alur lengkap `pending` → `verified` → `in_progress` → `done` (cek `sla_stopped_at` terisi) → `reopened` (wajib `reopen_note`, `sla_stopped_at` reset) → `in_progress` → `done` → `confirmed` + verifikasi seluruh entri `report_logs`

---

## Fase 2: Setup Project Flutter + Design System + Auth + 13 Layar UI

- [x] Verifikasi instalasi `flutter doctor` (Flutter SDK, JDK, Android SDK) sudah siap sebelum generate project. *(Terpasang: Flutter 3.50.2, OpenJDK 21, Android SDK 36.0.0)*
- [x] Buat project Flutter di `d:\Codinge_Here\Fixkampus\mobile` dengan `--org id.unesa.si --project-name fixkampus`.
- [x] Tambahkan dependencies di `pubspec.yaml`: `http`, `mobile_scanner`, `image_picker`, `qr_flutter`, `shared_preferences`, `intl`, `provider`.
- [x] Buat `lib/config/api_config.dart` dengan `--dart-define=API_BASE_URL` (default `http://127.0.0.1:8000/api`) dan helper `storageUrl()`.
- [x] Implementasikan `lib/core/app_theme.dart` sesuai Design System `MOBILE_DESIGN.md` (UNESA Blue `#0D47A1`, surface, tipografi, radius, spacing) serta komponen reusable (`StatusBadge`, `PriorityBadge`, `SlaCountdownBanner`, `ReportTimeline`).
- [x] Buat Dart Models (`User`, `Room`, `Facility`, `Report`, `ReportLog`) dengan `fromJson` yang aman terhadap nilai null.
- [x] Implementasikan `ApiClient`, `AuthService`, dan `AuthProvider` (persistensi token via `SharedPreferences`).
- [x] Bangun UI 13 layar sesuai `MOBILE_DESIGN.md`:
  - [x] 1. Splash Screen
  - [x] 2. Login Screen
  - [x] 3. Home Mahasiswa (+ BottomNav & FAB Scan QR)
  - [x] 4. Scan QR Screen
  - [x] 5. Form Laporan
  - [x] 6. Detail Laporan Mahasiswa
  - [x] 7. Riwayat Laporan Mahasiswa
  - [x] 8. Profil Mahasiswa
  - [x] 9. Dashboard Admin (+ BottomNav)
  - [x] 10. List Semua Laporan Admin
  - [x] 11. Detail Laporan Admin
  - [x] 12. Kelola Fasilitas & QR
  - [x] 13. Profil Admin

---

## Fase 3: Integrasi Penuh (QR, Upload Foto, SLA, Workflow & CRUD)

- [x] Integrasikan `Scan QR Screen` dengan `mobile_scanner` dan `GET /api/facilities/scan/{qr_code}` (auto-fill ke Form Laporan saat valid, pesan `"QR Code tidak dikenali"` saat tidak valid).
- [x] Integrasikan `Form Laporan` dengan `image_picker` (kamera/galeri) dan multipart upload `POST /api/reports`.
- [x] Integrasikan `SlaCountdownBanner` real-time (1 detik) dan `ReportTimeline` pada Layar 6 (Mahasiswa) & Layar 11 (Admin).
- [x] Integrasikan workflow Mahasiswa: tombol `Konfirmasi Selesai` (`POST /confirm`) dan tombol `Masih Rusak` dengan modal wajib `reopen_note` (`POST /reopen`) saat status `done`.
- [x] Integrasikan workflow Admin: `Verify Report`, `Assign Teknisi` (dengan auto pre-fill `technician_name` saat status `reopened`), dan `Tandai Selesai (Done)`.
- [x] Integrasikan `Dashboard Admin` (`GET /api/admin/dashboard`) dan filter pencarian/status/SLA Overdue pada `List Semua Laporan` & `Riwayat Laporan`.
- [x] Integrasikan `Kelola Fasilitas & QR`: CRUD Ruangan, CRUD Fasilitas, dan dialog preview QR Code (`qr_flutter`).
- [x] Pastikan seluruh state auto-refresh setelah aksi (submit, verify, assign, done, confirm, reopen, CRUD) dan tangani state loading/empty/error secara rapi.

---

## Fase 4: Analisis Kode, Konfigurasi Android Release & Build APK

- [x] Jalankan `flutter analyze` dan pastikan **0 errors** dan **0 warnings** kritis.
- [x] Terapkan konfigurasi `android/app/src/main/AndroidManifest.xml` (permissions `INTERNET`, `CAMERA`, `READ_MEDIA_IMAGES`, `READ_EXTERNAL_STORAGE` maxSdk 32, `usesCleartextTraffic="true"`, `android:label="FixKampus SI UNESA"`).
- [x] Terapkan konfigurasi `android/app/build.gradle(.kts)` (`applicationId = "id.unesa.si.fixkampus"`, `minSdk >= 21`, release build configuration).
- [x] Jalankan `flutter build apk --release --dart-define=API_BASE_URL=<TARGET_API_URL>` dan verifikasi file output `mobile/build/app/outputs/flutter-apk/app-release.apk` terbentuk dengan sukses. *(Terbentuk: `app-release.apk` 66.16 MB)*
- [ ] Lakukan smoke test instalasi `.apk` pada perangkat Android / emulator (login mahasiswa & admin, scan QR, submit foto, workflow SLA sampai confirmed). *(Belum ada perangkat Android/emulator terhubung via `adb devices`)*
