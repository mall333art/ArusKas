# ArusKas (Flutter + GetX)

Aplikasi mobile pencatat pemasukan dan pengeluaran pribadi (**mahasiswa & pekerja**) yang memprioritaskan akses **offline-first** menggunakan database lokal **SQLite (`sqflite`)** dan **ML Kit Text Recognition** di perangkat, dengan login akun **Google Firebase** opsional di tab Akun.

## Fitur Utama

- **Akses Langsung Tanpa Login (Offline-First)**: Langsung masuk ke Beranda tanpa hambatan login. Seluruh transaksi dan bukti nota disimpan di SQLite lokal (`local_guest`).
- **Login Google Firebase Opsional**: Tautkan akun Google di tab **Akun** saat online—catatan lokal yang sudah dibuat otomatis digabungkan ke akun Google Anda. Saat keluar akun, aplikasi otomatis kembali ke mode lokal di Beranda.
- **Scan Nota OCR Offline**: Potret nota lewat kamera atau pilih dari galeri, ekstrak nama toko/merchant, total nominal, tanggal, dan rekomendasi kategori langsung di perangkat menggunakan `google_mlkit_text_recognition`.
- **Catat Manual & CRUD Lengkap**: Tambah, lihat detail, perbarui, dan hapus transaksi pemasukan maupun pengeluaran dengan validasi form serta penyimpanan foto nota.
- **Riwayat & Filter**: Cari berdasarkan judul/kategori/catatan, filter per bulan, tipe transaksi, dan kategori.
- **Grafik Laporan & Ekspor CSV**: Grafik arus kas harian dan distribusi kategori (`fl_chart`), serta ekspor/bagikan laporan `.csv`.

## Arsitektur Proyek (GetX)

```text
lib/
├── main.dart
└── app/
    ├── bindings/       # Dependency injection GetX (InitialBinding)
    ├── controllers/    # Logika state & validasi (Auth, Finance, Form)
    ├── models/         # Model data & kategori transaksi
    ├── routes/         # Definisi route & GetPage
    ├── services/       # Database SQLite, ML Kit OCR, Auth, CSV, Konektivitas
    ├── theme/          # Tema Material 3 Emerald Teal
    ├── utils/          # Formatter mata uang Rupiah & tanggal Indonesia
    └── views/          # Halaman UI murni tanpa logika bisnis
```

## Cara Menjalankan Secara Lokal

1. Pastikan **Flutter SDK** (`>= 3.22`) sudah terpasang di komputer Anda.
2. Masuk ke folder `flutter_aruskas`, lalu buat file platform Android/iOS dan unduh dependensi:
   ```bash
   cd flutter_aruskas
   flutter create . --org com.aruskas.app
   flutter pub get
   ```
3. *(Opsional untuk Login Google Firebase)* Konfigurasikan Firebase menggunakan FlutterFire CLI atau letakkan `google-services.json` di `android/app/`:
   ```bash
   flutterfire configure
   ```
   > Jika Firebase belum dikonfigurasi, aplikasi tetap berjalan penuh dalam **Mode Lokal (Tanpa Login)**.
4. Pastikan izin kamera aktif pada `android/app/src/main/AndroidManifest.xml` jika dibutuhkan oleh perangkat target (`<uses-permission android:name="android.permission.CAMERA"/>`).
5. Jalankan aplikasi atau build APK rilis:
   ```bash
   flutter run
   flutter build apk --release
   ```
