# ArusKas (Flutter — Tanpa GetX, Siap Visual Studio Code)

Aplikasi mobile pencatat pemasukan dan pengeluaran pribadi (**mahasiswa & pekerja**) berbasis Flutter dengan arsitektur standar bawaan Flutter (**`ChangeNotifier`**, **`ValueNotifier`**, **`StatefulWidget`**, dan **`Navigator`**) tanpa dependensi state management pihak ketiga.

## Fitur Utama

- **Akses Langsung Tanpa Login (Offline-First)**: Langsung masuk ke **Beranda** tanpa hambatan login. Seluruh transaksi dan bukti nota disimpan di SQLite lokal (`local_guest`).
- **Login Google Firebase Opsional**: Tautkan akun Google di tab **Akun** saat online—catatan lokal yang sudah dibuat otomatis digabungkan ke akun Google Anda. Saat keluar akun, aplikasi otomatis kembali ke mode lokal di Beranda.
- **Scan Nota OCR Offline**: Potret nota lewat kamera atau pilih dari galeri, ekstrak nama toko/merchant, total nominal, tanggal, dan rekomendasi kategori langsung di perangkat menggunakan `google_mlkit_text_recognition`.
- **Catat Manual & CRUD Lengkap**: Tambah, lihat detail, perbarui, dan hapus transaksi pemasukan maupun pengeluaran dengan validasi form serta penyimpanan foto nota.
- **Riwayat & Filter**: Cari berdasarkan judul/kategori/catatan, filter per bulan, tipe transaksi, dan kategori.
- **Grafik Laporan & Ekspor CSV**: Grafik arus kas harian dan distribusi kategori (`fl_chart`), serta ekspor/bagikan laporan `.csv`.

## Cara Menjalankan di Visual Studio Code

1. Pastikan **Flutter SDK** (`>= 3.22`) dan ekstensi **Flutter** & **Dart** sudah terpasang di **Visual Studio Code**.
2. Buka folder `flutter_aruskas` di Visual Studio Code (`File -> Open Folder... -> flutter_aruskas`).
3. Buka Terminal di VS Code (`Ctrl + \``), lalu lengkapi file platform Android (gradle wrapper) dan unduh dependensi:
   ```bash
   flutter create --platforms=android .
   flutter pub get
   ```
   > Perintah `flutter create --platforms=android .` tidak akan menimpa kode di `lib/`, `test/`, atau `pubspec.yaml`, dan memastikan Gradle wrapper lokal lengkap.
4. *(Opsional untuk Login Google Firebase)* Konfigurasikan Firebase dengan FlutterFire CLI atau salin `google-services.json` ke `android/app/`:
   ```bash
   flutterfire configure
   ```
   > Jika Firebase belum dikonfigurasi, aplikasi tetap berjalan penuh dalam **Mode Lokal (Tanpa Login)**.
5. Pilih perangkat Android fisik atau Android Emulator pada bilah status kanan bawah VS Code, lalu tekan **`F5`** (atau gunakan konfigurasi **ArusKas (Debug)** di tab Run & Debug).
6. Untuk menjalankan unit test di VS Code:
   ```bash
   flutter test
   ```
