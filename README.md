# FixKampus SI UNESA — Panduan Client, Instalasi APK & Menjalankan Lokal di VS Code

Aplikasi pelaporan dan pemantauan kerusakan fasilitas perkuliahan & laboratorium Prodi S1 Sistem Informasi UNESA (Gedung A10).

---

## 1. Isi Paket Proyek
- `FixKampus_v1.2.0.apk` — File APK Android final siap instal di semua perangkat (universal ARM64 + ARMv7 + x86_64), bawaan terhubung ke **Tencent Cloud VPS (`SINGAPORE - 2`)**.
- `backend/` — Source code REST API Laravel + seeder 52 ruangan Gedung A10 & 160 fasilitas.
- `mobile/` — Source code Flutter (Android & Web Edge).
- `.vscode/launch.json` — Konfigurasi *Run / Debug* siap pakai untuk VS Code.
- `ACCOUNTS.md` — Daftar akun login demo dan daftar lengkap 52 kode QR ruangan Gedung A10.
- `QR_DUMMY_RUANGAN_A100101.png` — Contoh QR Code ruangan (`FIX-SI-A100101`) siap uji scan kamera.
- `FIXKAMPUS_PRD_ARSITEKTUR.pdf` — Dokumentasi PRD, alur penggunaan + screenshot, arsitektur sistem, dan peta koneksi.

---

## 2. Cara Pakai Langsung via APK (Tanpa Setup Laptop)
1. Salin `FixKampus_v1.2.0.apk` ke HP Android lalu instal (izinkan *Install from unknown sources* jika diminta).
2. Buka aplikasi **FixKampus**:
   - **Tencent Cloud VPS (`SINGAPORE - 2` • `Default`)** aktif otomatis dan online 24/7.
   - **ODC Cloud VPS (`JAKARTA - 1` • `Backup`)** tersedia di pemilih server sebagai server cadangan.
3. Login memakai akun di `ACCOUNTS.md` (atau tekan **Daftar sekarang** untuk akun mahasiswa baru):
   - **Mahasiswa:** NIM `24051214220` / password `reza123`
   - **Admin Prodi:** Username `admin` / password `admin123`
4. Untuk uji scan kamera, arahkan ke `QR_DUMMY_RUANGAN_A100101.png` atau ketik kode `FIX-SI-A100101` lewat menu **Input Kode QR Manual**.

---

## 3. Tutorial Menjalankan di Laptop Lokal via VS Code (USB Debugging & Wi-Fi)

Seluruh fitur tetap mendukung server cloud (**Tencent Cloud VPS** & **ODC Cloud VPS**), sekaligus dapat dijalankan ke backend lokal di laptop client menggunakan **USB Debugging** maupun **Wi-Fi**.

### Prasyarat di Laptop Client
1. **VS Code** + ekstensi **Flutter** dan **Dart**.
2. **PHP >= 8.2**, **Composer**, dan **MySQL 8.x / MariaDB** (bisa memakai **Laragon** atau **XAMPP**).
3. **Flutter SDK** (`>= 3.24`) dan **Android SDK / Platform Tools (`adb`)** jika ingin memakai USB Debugging atau build ulang APK.

---

### Langkah A — Jalankan Backend Laravel Lokal di VS Code
1. Buka folder `Fixkampus` di **VS Code** (`File -> Open Folder -> Fixkampus`).
2. Pastikan MySQL di Laragon/XAMPP berjalan, lalu buat database kosong bernama `fixkampus_db`.
3. Buka terminal VS Code (`Ctrl + ~`), masuk ke folder `backend`:
   ```powershell
   cd backend
   ```
4. Jika `.env` belum ada, salin dari `.env.example`:
   ```powershell
   copy .env.example .env
   ```
   Sesuaikan `DB_USERNAME` / `DB_PASSWORD` di `.env` jika MySQL laptop Anda memakai password.
5. Instal dependensi & isi database Gedung A10:
   ```powershell
   composer install
   php artisan key:generate
   php artisan storage:link
   php artisan migrate --seed
   ```
6. Jalankan server lokal di `0.0.0.0:8000` agar dapat diakses oleh **USB Debugging** maupun **Wi-Fi**:
   ```powershell
   php artisan serve --host=0.0.0.0 --port=8000
   ```
   Verifikasi server aktif dengan membuka `http://127.0.0.1:8000/up` di browser (`200 OK`).

---

### Langkah B — Menghubungkan HP ke Laptop via **USB Debugging**
1. Di HP Android: buka **Pengaturan → Tentang Ponsel** → ketuk **Nomor Versi / MIUI Version** 7x hingga **Opsi Pengembang** aktif.
2. Masuk ke **Opsi Pengembang** → aktifkan **USB Debugging** (untuk HP Xiaomi/Redmi, aktifkan juga *Install via USB* / *USB Debugging (Security Settings)* jika ingin `flutter run` langsung).
3. Sambungkan HP ke laptop via kabel USB dan pilih **Izinkan / Allow** pada popup RSA debugging di layar HP.
4. Buka terminal baru di VS Code dan jalankan:
   ```powershell
   adb devices
   adb reverse tcp:8000 tcp:8000
   ```
   Pastikan perangkat tampil berstatus `device`.
5. **Cara menggunakan di aplikasi / VS Code:**
   - **Jika memakai APK terinstal (`FixKampus_v1.2.0.apk`):** Buka aplikasi → ketuk tombol **Server** di bagian bawah layar Login (atau **Profil → Server API**) → pilih **USB Debugging** → tekan **Tes Koneksi** → **Simpan Server**.
   - **Jika menjalankan source code dari VS Code:** Tekan `F5` (atau tab **Run and Debug**) dan pilih konfigurasi **`FixKampus (Local USB Debugging - 127.0.0.1:8000)`**, atau jalankan lewat terminal:
     ```powershell
     cd mobile
     flutter pub get
     flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
     ```

---

### Langkah C — Menghubungkan HP ke Laptop via **Wi-Fi** (Tanpa Kabel)
1. Pastikan **Laptop** dan **HP Android** terhubung ke **jaringan Wi-Fi yang sama** (pastikan juga backend lokal berjalan dengan `--host=0.0.0.0 --port=8000` dan Windows Firewall mengizinkan akses masuk ke port `8000` / PHP).
2. Cek alamat IPv4 laptop di terminal VS Code:
   ```powershell
   ipconfig
   ```
   Catat IPv4 pada adapter Wi-Fi, contoh: `192.168.1.25`.
3. Di aplikasi FixKampus pada HP:
   - Buka **Server** (di layar Login atau **Profil → Server API**).
   - Ketuk ikon **Pensil** pada kartu **Wi-Fi**.
   - Ubah **Alamat IP / URL Server** menjadi `http://192.168.1.25:8000/api` (sesuai IPv4 laptop Anda) → **Simpan**.
   - Pilih kartu **Wi-Fi** → tekan **Tes Koneksi** → setelah tampil terhubung, tekan **Simpan Server**.

---

### Langkah D — Beralih ke Server Cloud (`Tencent` & `ODC`)
Kapan pun ingin memakai server cloud tanpa menjalankan laptop:
1. Buka menu **Server** di layar Login atau **Profil → Server API**.
2. Pilih **Tencent Cloud VPS (`SINGAPORE - 2` • `Default`)** untuk server utama 24/7, atau **ODC Cloud VPS (`JAKARTA - 1` • `Backup`)** sebagai cadangan.
3. Kedua server cloud tetap aktif dan tidak terganggu oleh perubahan mode lokal.

---

## 4. Build Ulang APK Final (Jika Ada Modifikasi Kode di Laptop)
```powershell
cd mobile
flutter pub get
flutter analyze --no-fatal-infos
flutter build apk --release --dart-define=API_BASE_URL=http://129.226.82.190/api
```
Output APK berada di `mobile/build/app/outputs/flutter-apk/app-release.apk`.
