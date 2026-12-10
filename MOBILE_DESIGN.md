# MOBILE_DESIGN.md — FixKampus SI UNESA (Flutter Android)

Spesifikasi Design System, 13 layar Figma, konfigurasi API, dan konfigurasi Android release di `d:\Codinge_Here\Fixkampus\mobile`.

---

## 1. Design System (Acuan Figma Design PRD)

### 1.1 Palet Warna
| Token | Hex | Penggunaan |
| :--- | :--- | :--- |
| `primary` | `#0D47A1` | Header UNESA Blue, tombol utama, active tab, splash background |
| `primaryLight` | `#1E63D5` | Gradien halus/aksen header, tombol sekunder aktif |
| `accent` | `#F59E0B` | Aksen kuning-emas UNESA, badge perhatian |
| `background` | `#F5F7FA` | Scaffold background seluruh layar |
| `surface` | `#FFFFFF` | Card, modal bottom sheet, input field |
| `border` | `#E2E8F0` | Garis tepi card (`1px`), divider, input border |
| `textPrimary` | `#0F172A` | Judul, teks utama |
| `textSecondary` | `#64748B` | Subtitle, timestamp, metadata ruangan |
| `success` | `#16A34A` | Teks/ikon status positif |
| `warning` | `#D97706` | Teks/ikon peringatan SLA / pending |
| `danger` | `#DC2626` | Error, `reopened`, SLA breached, tombol Logout |

### 1.2 Badge 6 Status Laporan
| Status | Label UI | Background Hex | Text/Border Hex |
| :--- | :--- | :--- | :--- |
| `pending` | `Pending` | `#FEF3C7` | `#B45309` |
| `verified` | `Verified` | `#DBEAFE` | `#1D4ED8` |
| `in_progress` | `In Progress` | `#EDE9FE` | `#6D28D9` |
| `done` | `Done` | `#D1FAE5` | `#047857` |
| `confirmed` | `Confirmed` | `#DCFCE7` | `#15803D` |
| `reopened` | `Reopened` | `#FEE2E2` | `#B91C1C` |

### 1.3 Badge Prioritas
- `high`: bg `#FEE2E2`, text `#B91C1C` (`High • SLA 24j`)
- `medium`: bg `#FEF3C7`, text `#B45309` (`Medium • SLA 48j`)
- `low`: bg `#E0F2FE`, text `#0369A1` (`Low • SLA 72j`)

### 1.4 Tipografi, Radius & Spacing
- **Font Family:** `Inter` (fallback `Roboto` bawaan Android; bisa via `google_fonts` atau default Material 3 `Roboto` agar offline-safe).
- **Skala Tipografi:**
  - `H1`: `22sp`, `FontWeight.w700`
  - `H2`: `18sp`, `FontWeight.w600`
  - `H3`: `16sp`, `FontWeight.w600`
  - `Body`: `14sp`, `FontWeight.w400`
  - `Caption`: `12sp`, `FontWeight.w400`
  - `Badge`: `11sp`, `FontWeight.w600`
- **Border Radius:** Card `12px`, Button & TextField `10px`, Status Badge pill `999px`, Modal Sheet top `16px`.
- **Spacing:** Screen horizontal padding `16px`, jarak antar card `12px`, internal card padding `14px–16px`, tinggi tombol utama `48px`.

---

## 2. Konfigurasi API (`lib/config/api_config.dart`)

Wajib dipusatkan di satu file agar pergantian IP LAN lokal ↔ URL production/tunnel cukup lewat `--dart-define`:

```dart
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static String get origin {
    return baseUrl.endsWith('/api')
        ? baseUrl.substring(0, baseUrl.length - 4)
        : baseUrl;
  }

  static String? storageUrl(String? photoPath) {
    if (photoPath == null || photoPath.isEmpty) return null;
    if (photoPath.startsWith('http://') || photoPath.startsWith('https://')) {
      return photoPath;
    }
    final clean = photoPath.startsWith('/') ? photoPath.substring(1) : photoPath;
    return '$origin/storage/$clean';
  }
}
```

Contoh build APK dengan URL server/tunnel:
```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.fixkampus.example.com/api
```

---

## 3. Komponen Reusable Wajib

1. **`StatusBadge(status)`**: Pill badge 6 warna sesuai tabel 1.2.
2. **`PriorityBadge(priority)`**: Pill badge `Low` / `Medium` / `High`.
3. **`SlaCountdownBanner(report)`**:
   - Menggunakan `Timer.periodic(Duration(seconds: 1))` yang di-`dispose()` dengan benar.
   - Jika `status == 'done' || status == 'confirmed'`:
     - Timer **berhenti**. Tampilkan `"SLA Terpenuhi (Selesai tepat waktu)"` (hijau) jika `slaBreached == false`, atau `"SLA Terlewati"` (merah) jika `slaBreached == true`.
   - Jika status aktif (`pending`, `verified`, `in_progress`, `reopened`):
     - Hitung selisih real-time `slaDeadline.difference(DateTime.now())`.
     - Jika sisa > 0: tampilkan format `Sisa SLA: JJ:MM:DD` (warna biru jika > 6 jam, amber jika ≤ 6 jam).
     - Jika sisa ≤ 0: tampilkan `"SLA Overdue"` (merah `#FEE2E2` / `#DC2626`).
4. **`ReportTimeline(logs)`**:
   - Stepper vertikal dari array `report.logs` (`status`, `note`, `changed_by.name`, `created_at` diformat `dd MMM yyyy, HH:mm`).
   - Titik aktif/terbaru berwarna `primary` (atau `danger` jika `reopened`, `success` jika `confirmed`).

---

## 4. Spesifikasi Detail 13 Layar Flutter

### 1. Splash Screen (`splash_screen.dart`)
- **UI:** Background `#0D47A1`, logo/ikon FixKampus SI UNESA, judul `FixKampus SI UNESA`, subtitle `Lapor • Pantau • Selesai`, indikator loading putih di bawah.
- **Logic:** Baca token dari `SharedPreferences`. Jika ada, panggil `GET /api/me`:
  - Valid + `role == 'mahasiswa'` → `/mahasiswa/home`
  - Valid + `role == 'admin'` → `/admin/dashboard`
  - Tidak ada token / `401` → hapus token → `/login`.

### 2. Login Screen (`login_screen.dart`)
- **UI:** Header logo FixKampus SI UNESA, judul `Masuk ke Akun Anda`, form card putih:
  - Input `NIM / Username` (validasi wajib diisi).
  - Input `Password` (obscureText + ikon toggle mata, validasi wajib diisi).
  - Tombol full-width `Login` (`#0D47A1`, loading spinner saat submit).
- **Action:** `POST /api/login` → simpan `token` & `user` → arahkan sesuai `role`. Error `401`/`422` tampilkan `SnackBar` merah.

### 3. Home Mahasiswa (`mahasiswa/home_mahasiswa_screen.dart`)
- **Navigation Shell:** BottomNavigationBar 3 tab: `Beranda`, `Riwayat`, `Profil` + tombol tengah/FAB menonjol **`Scan QR`**.
- **UI:**
  - Header biru: `Halo, {user.name}!` + subteks NIM (`{user.username}`).
  - 2 kartu statistik ringkas (sejajar): `Total Laporan` & `Dalam Proses` (`pending + verified + in_progress + reopened`).
  - Banner/Tombol cepat `Scan QR Fasilitas` → buka Layar 4.
  - Section `Laporan Terbaru` (maks 5 item dari `GET /api/reports`, pull-to-refresh). Tap item → Layar 6.

### 4. Scan QR Screen (`mahasiswa/scan_qr_screen.dart`)
- **UI:** Kamera `MobileScanner` full-screen dengan overlay gelap + kotak viewfinder di tengah, teks instruksi `Arahkan kamera ke QR Code fasilitas`, tombol toggle Flash/Torch di AppBar.
- **Logic:**
  - Debounce scan (`isProcessing` flag) agar tidak memanggil API berulang.
  - Panggil `GET /api/facilities/scan/{qrCode}`:
    - `200 OK` → navigasi `pushReplacement` ke Layar 5 (Form Laporan) membawa objek `Facility`.
    - `404` → tampilkan banner/SnackBar `"QR Code tidak dikenali"`, lalu izinkan scan ulang setelah 2 detik.

### 5. Form Laporan (`mahasiswa/report_form_screen.dart`)
- **UI:** AppBar `Form Laporan`.
  - Card read-only (auto-fill): Nama Fasilitas, Ruangan (`floor • room_number`), dan Kode QR.
  - Area `Foto Kerusakan` (wajib): tap membuka pilihan `Kamera` / `Galeri` (`image_picker`, `imageQuality: 75`, `maxWidth: 1280`), tampilkan preview foto setelah dipilih.
  - Input `Deskripsi Kerusakan` (multiline, min 5 karakter).
  - Pilihan `Prioritas` (3 chip/segmented button): `Low (72j)`, `Medium (48j)` (default), `High (24j)`.
  - Tombol full-width `Kirim Laporan`.
- **Validasi:** Tolak submit jika foto belum dipilih atau deskripsi < 5 karakter.
- **Action:** `POST /api/reports` (multipart) → sukses tampilkan SnackBar & kembali ke Home/Riwayat sambil refresh data.

### 6. Detail Laporan Mahasiswa (`mahasiswa/report_detail_screen.dart`)
- **UI:** AppBar `Detail Laporan`.
  - `SlaCountdownBanner(report)` di bagian atas.
  - Foto bukti kerusakan (tap untuk zoom/preview; fallback placeholder jika null).
  - Card info: Fasilitas, Ruangan, Prioritas, StatusBadge, Nama Teknisi (jika sudah di-assign), Deskripsi, dan kotak peringatan merah `Catatan Reopen` jika `reopen_note != null`.
  - Card `Timeline Status` menggunakan `ReportTimeline(report.logs)`.
- **Aksi Kondisional (hanya muncul saat `report.status == 'done'`):**
  - Sticky bottom bar dengan 2 tombol sejajar:
    - **`Masih Rusak`** (outline/merah): membuka `AlertDialog`/`BottomSheet` berisi TextField wajib `Alasan / Catatan Kerusakan` (`min 5 karakter`) + tombol `Kirim Reopen` → `POST /api/reports/{id}/reopen`.
    - **`Konfirmasi Selesai`** (hijau `#16A34A`): dialog konfirmasi singkat → `POST /api/reports/{id}/confirm`.

### 7. Riwayat Laporan (`mahasiswa/report_history_screen.dart`)
- **UI:** AppBar `Riwayat Laporan`.
  - Horizontal filter chips: `Semua`, `Pending`, `Verified`, `In Progress`, `Done`, `Confirmed`, `Reopened`.
  - List laporan (`RefreshIndicator`) dengan kartu menampilkan fasilitas, ruangan, waktu buat, `PriorityBadge`, `StatusBadge`, dan ringkasan SLA. Tap → Layar 6.

### 8. Profil Mahasiswa (`mahasiswa/profile_mahasiswa_screen.dart`)
- **UI:** Header biru dengan avatar lingkaran inisial nama (misal `RM`), Nama Lengkap, NIM, badge role `Mahasiswa`.
  - Info card (Program Studi: `S1 Sistem Informasi UNESA`, Role: `Mahasiswa Pelapor`, Endpoint Server aktif).
  - Tombol merah `Logout` (dialog konfirmasi → `POST /api/logout` → bersihkan token → `/login`).

### 9. Dashboard Admin (`admin/dashboard_admin_screen.dart`)
- **Navigation Shell:** BottomNavigationBar 4 tab: `Dashboard`, `Laporan`, `Fasilitas`, `Profil`.
- **UI:** AppBar `Dashboard Admin` (sapaan `Halo, {user.name}`).
  - Grid 2x2 KPI Cards dari `GET /api/admin/dashboard`:
    1. `Total Laporan` (biru)
    2. `Pending / Perlu Verifikasi` (amber)
    3. `In Progress` (ungu)
    4. `SLA Overdue` (merah)
  - Card `Tingkat Kepatuhan SLA`: progress indicator persentase `sla_on_time_rate%` + jumlah `Confirmed` & `Reopened`.
  - Section `Laporan Terbaru` (5 item, tap → Layar 11).

### 10. List Semua Laporan (`admin/admin_reports_screen.dart`)
- **UI:** AppBar `Semua Laporan`.
  - Search bar (cari fasilitas/ruangan/deskripsi/pelapor).
  - Horizontal filter chips status (`Semua`, `Pending`, `Verified`, `In Progress`, `Done`, `Confirmed`, `Reopened`) + filter chip `SLA Overdue`.
  - List laporan dengan `StatusBadge`, `PriorityBadge`, nama pelapor, teknisi (jika ada), dan chip status SLA. Tap → Layar 11.

### 11. Detail Laporan Admin (`admin/admin_report_detail_screen.dart`)
- **UI:** Mirip Layar 6 (`SlaCountdownBanner`, foto kerusakan, info fasilitas/pelapor, kotak merah `reopen_note` jika ada, dan `ReportTimeline(logs)`).
- **Panel Aksi Admin Kondisional:**
  - Jika `status == 'pending'`: tombol penuh **`Verify Report`** (`#0D47A1`) → `POST /api/reports/{id}/verify`.
  - Jika `status == 'verified'` atau `status == 'reopened'`:
    - TextField **`Nama Teknisi`** (contoh placeholder `"Pak Budi - Teknisi Gedung"`).
    - **Wajib pre-fill:** Saat `status == 'reopened'` dan `report.technicianName != null`, otomatis isi nilai awal controller dengan `report.technicianName` agar Admin bisa langsung assign ulang atau mengganti nama teknisi.
    - Tombol penuh **`Assign Teknisi`** → `POST /api/reports/{id}/assign`.
  - Jika `status == 'in_progress'`:
    - Info teknisi bertugas + tombol penuh **`Tandai Selesai (Done)`** (`#16A34A`) → `POST /api/reports/{id}/done`.
  - Jika `status == 'done'`: banner info `"Menunggu konfirmasi dari mahasiswa pelapor."`
  - Jika `status == 'confirmed'`: banner hijau `"Laporan telah selesai dan dikonfirmasi pelapor."`

### 12. Kelola Fasilitas & QR (`admin/manage_facilities_screen.dart`)
- **UI:** AppBar `Kelola Fasilitas & QR` dengan TabBar 2 tab: **`Fasilitas`** dan **`Ruangan`**, serta FAB `+`.
- **Tab Fasilitas:**
  - List fasilitas menampilkan Nama, Kategori, Ruangan (`floor • room_number`), kode `qr_code`, badge `active/inactive`.
  - Tombol aksi per item:
    - **Ikon QR Code**: membuka dialog menampilkan QR visual (`QrImageView` dari `qr_flutter`) + teks `qr_code` + info ruangan.
    - **Edit** (modal form ubah ruangan/nama/kategori/status) & **Hapus** (konfirmasi).
  - FAB `+`: modal tambah fasilitas (dropdown Ruangan, Nama, Kategori, QR Code opsional auto-generate).
- **Tab Ruangan:**
  - List ruangan (`floor`, `room_number`, `name`, jumlah fasilitas) + aksi Edit & Hapus.
  - FAB `+`: modal tambah ruangan (`floor`, `room_number`, `name`).

### 13. Profil Admin (`admin/profile_admin_screen.dart`)
- **UI:** Header biru dengan avatar inisial, Nama (`Budi Santoso`), username (`admin`), badge role `Admin Prodi`.
  - Info card (Unit: `Prodi Sistem Informasi UNESA`, Role: `Admin Pengelola`).
  - Tombol merah `Logout` → `POST /api/logout` → `/login`.

---

## 5. Package Flutter Wajib (`pubspec.yaml`)

- `http` — REST API & `MultipartRequest` upload foto
- `mobile_scanner` — Scan QR Code kamera
- `image_picker` — Ambil foto kerusakan (kamera/galeri)
- `qr_flutter` — Render QR Code fasilitas pada Layar 12
- `shared_preferences` — Persistensi Bearer token & user session
- `intl` — Format tanggal & waktu lokal (`dd MMM yyyy, HH:mm`)
- `provider` — State management ringan (`AuthProvider`, `ReportProvider`, `FacilityProvider`)

---

## 6. Konfigurasi Android Wajib (Build Release `.apk`)

### 6.1 `android/app/src/main/AndroidManifest.xml`
Tambahkan permissions di atas `<application>`:
```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
```
Pada tag `<application>`:
```xml
android:label="FixKampus SI UNESA"
android:usesCleartextTraffic="true"
```

### 6.2 `android/app/build.gradle` atau `build.gradle.kts`
- `applicationId`: `"id.unesa.si.fixkampus"`
- `minSdk`: minimal `21` (disarankan `21` atau `23` sesuai kompatibilitas `mobile_scanner`)
- `compileSdk` & `targetSdk`: default stabil Flutter SDK terbaru (≥ `34`)
- Release signing: gunakan debug signing fallback sementara jika keystore produksi belum tersedia, atau siapkan `key.properties` bila keystore disediakan, agar `flutter build apk --release` menghasilkan `build/app/outputs/flutter-apk/app-release.apk` tanpa error.
