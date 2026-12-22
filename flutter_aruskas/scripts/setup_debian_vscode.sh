#!/usr/bin/env bash
set -euo pipefail

echo "============================================================"
echo "  Setup ArusKas Flutter untuk VS Code di Linux Debian 13"
echo "============================================================"

# 1. Cek tool dasar
for cmd in flutter dart java keytool; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "[ERROR] Perintah '$cmd' belum ditemukan di PATH."
    echo "        Pastikan Flutter SDK dan OpenJDK (java/keytool) sudah terpasang."
    exit 1
  fi
done

echo "[OK] Flutter: $(flutter --version | head -n 1)"
echo "[OK] Java   : $(java -version 2>&1 | head -n 1)"

# 2. Cek paket build Linux Desktop di Debian 13
missing_pkgs=()
for pkg in clang cmake ninja-build pkg-config libgtk-3-dev; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    missing_pkgs+=("$pkg")
  fi
done

if [ ${#missing_pkgs[@]} -gt 0 ]; then
  echo "[INFO] Untuk target Linux Desktop di Debian 13, disarankan menginstal:"
  echo "       sudo apt update && sudo apt install -y ${missing_pkgs[*]}"
else
  echo "[OK] Paket build Linux Desktop Debian 13 lengkap."
fi

# 3. Lengkapi folder platform (Gradle wrapper, linux/, web/) tanpa menimpa lib/ atau config Firebase
echo ""
echo "[1/4] Menyiapkan platform android, linux, dan web..."
flutter create --platforms=android,linux,web --project-name aruskas_flutter .

# 4. Unduh dependensi Dart/Flutter
echo ""
echo "[2/4] Mengunduh dependensi Pub..."
flutter pub get

# 5. Siapkan aset WebAssembly SQLite untuk Chrome
echo ""
echo "[3/4] Menyiapkan sqlite3.wasm untuk target Chrome (sqflite_common_ffi_web)..."
dart run sqflite_common_ffi_web:setup

# 6. Pastikan ~/.android/debug.keystore ada dan tampilkan SHA-1 untuk Google Auth
echo ""
echo "[4/4] Memeriksa SHA-1 debug keystore lokal..."
mkdir -p "$HOME/.android"
KEYSTORE="$HOME/.android/debug.keystore"
if [ ! -f "$KEYSTORE" ]; then
  echo "[INFO] Membuat debug.keystore baru di $KEYSTORE..."
  keytool -genkey -v -keystore "$KEYSTORE" \
    -storepass android -alias androiddebugkey -keypass android \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=ID"
fi

echo ""
echo "------------------------------------------------------------"
echo "Sidik jari sertifikat debug laptop Anda (untuk Google Auth):"
keytool -list -v -keystore "$KEYSTORE" -alias androiddebugkey \
  -storepass android -keypass android | grep -E "SHA1:|SHA256:" || true
echo "------------------------------------------------------------"
echo "Jika mengalami ApiException: 10 saat login Google di HP/Emulator Android:"
echo "1) Buka Firebase Console -> Project Settings -> App Android (com.aistudio.aruskas.mxpkwq):"
echo "   https://console.firebase.google.com/project/ai-studio-applet-webapp-1d902/settings/general"
echo "2) Klik 'Add fingerprint' lalu tempel SHA-1 di atas."
echo "3) Unduh google-services.json terbaru ke android/app/google-services.json."
echo ""
echo "Menjalankan flutter doctor ringkas..."
flutter doctor
echo ""
echo "Selesai! Pilih perangkat (Android / Chrome / Linux) di VS Code lalu tekan F5."
