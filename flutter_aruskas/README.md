# ArusKas — Flutter + GetX (Siap VS Code di Linux Debian 13)

Aplikasi mobile **Flutter & Dart** dengan arsitektur **GetX** (`controller`, `binding`, `route`) yang siap dikerjakan di **Visual Studio Code (Linux Debian 13)** untuk target **Android**, **Chrome (Web)**, maupun **Linux Desktop**.

## Fitur Utama & Pemenuhan Rubrik Tugas Akhir

- **GetX Penuh**: `GetMaterialApp`, `Routes`/`AppPages`, `Bindings` (`InitialBinding`, `ShellBinding`, `TransactionFormBinding`), `GetxController`, `GetxService`, dan `Obx`.
- **Firebase Auth + Google Sign-In + Mode Tamu**:
  - Sudah terhubung ke project Firebase `ai-studio-applet-webapp-1d902` (`google-services.json`, `firebase_options.dart`, dan `serverClientId` Web OAuth terpasang).
  - Mendukung Email/Password, Google Sign-In (Android & Chrome popup), serta Mode Tamu offline.
- **CRUD Cloud Firestore + Cache SQLite Lintas Platform**:
  - Android menggunakan `sqflite`, Linux Desktop menggunakan `sqflite_common_ffi`, dan Chrome Web menggunakan `sqflite_common_ffi_web` (IndexedDB).
  - Sinkronisasi dua arah dengan database Firestore `ai-studio-android-aruskas-01242624-ba06-4eb1-9fa4-08c9747f6845`.
- **Fitur Perangkat**: Kamera + ML Kit OCR offline (Android), serta Notifikasi Pengingat Harian (Android & uji notifikasi Linux Desktop).

## Cara Menjalankan di VS Code (Linux Debian 13)

1. Buka folder `flutter_aruskas` di **Visual Studio Code** (`File -> Open Folder... -> flutter_aruskas`).
2. Pastikan dependensi Linux Desktop Debian 13 (jika ingin menguji target `-d linux`) sudah terpasang:
   ```bash
   sudo apt update && sudo apt install -y clang cmake ninja-build pkg-config libgtk-3-dev
   ```
3. Jalankan skrip setup sekali dari terminal VS Code (`Ctrl + \``) atau jalankan task **`Setup Debian 13 + Gradle Wrapper + Pub Get`** (`Ctrl+Shift+P` -> `Tasks: Run Task`):
   ```bash
   chmod +x scripts/setup_debian_vscode.sh
   ./scripts/setup_debian_vscode.sh
   ```
4. **Agar Google Sign-In di Android dari laptop Debian 13 langsung lancar tanpa `ApiException: 10`**:
   - Skrip di atas akan mencetak **SHA-1** `~/.android/debug.keystore` laptop Anda.
   - Buka Firebase Console -> Project Settings -> App Android `com.aistudio.aruskas.mxpkwq` -> **Add fingerprint**, tempel SHA-1 laptop Anda, lalu perbarui `android/app/google-services.json` bila perlu.
5. Pilih konfigurasi Run & Debug di tab sebelah kiri VS Code lalu tekan **`F5`**:
   - **ArusKas (Android Debug)**: Semua fitur penuh (Auth, Firestore, Kamera ML Kit OCR, Notifikasi).
   - **ArusKas (Chrome Web - Port 8080)**: Uji UI, SQLite Web, Email/Google Popup Auth & Firestore.
   - **ArusKas (Linux Desktop)**: Uji cepat UI, grafik, CSV, dan SQLite FFI dalam Mode Tamu.
6. Untuk test & rilis APK:
   ```bash
   flutter analyze && flutter test
   flutter build apk --release
   ```
