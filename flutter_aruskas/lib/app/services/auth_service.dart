import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';

class AuthService extends GetxService {
  static const String _guestModeKey = 'aruskas_guest_mode';
  bool _googleSignInInitialized = false;

  bool get isPlatformSupported => DefaultFirebaseOptions.isSupportedPlatform;

  bool get isFirebaseReady => isPlatformSupported && Firebase.apps.isNotEmpty;

  User? get currentUser =>
      isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> authStateChanges() {
    if (!isFirebaseReady) {
      return Stream<User?>.value(null);
    }
    return FirebaseAuth.instance.authStateChanges();
  }

  Future<bool> hasChosenGuestMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_guestModeKey) ?? false;
  }

  Future<void> setGuestMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestModeKey, value);
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _ensureFirebaseReady();
    try {
      return await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw StateError(_mapAuthError(e));
    }
  }

  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    _ensureFirebaseReady();
    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null && name.trim().isNotEmpty) {
        await user.updateDisplayName(name.trim());
        await user.reload();
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw StateError(_mapAuthError(e));
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    _ensureFirebaseReady();

    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.addScope('email');
        provider.addScope('profile');
        return await FirebaseAuth.instance.signInWithPopup(provider);
      }

      if (!_googleSignInInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: DefaultFirebaseOptions.googleWebClientId,
        );
        _googleSignInInitialized = true;
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final clientAuth = await googleUser.authorizationClient.authorizeScopes([
        'email',
        'profile',
      ]);

      final idToken = googleUser.authentication.idToken;
      final accessToken = clientAuth.accessToken;

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      return await FirebaseAuth.instance.signInWithCredential(credential);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw StateError('Login Google dibatalkan.');
      }
      throw StateError(_mapGoogleError(e.toString()));
    } on PlatformException catch (e) {
      throw StateError(_mapGoogleError('${e.code}: ${e.message ?? ''}'));
    } on FirebaseAuthException catch (e) {
      throw StateError(_mapAuthError(e));
    }
  }

  Future<void> signOut() async {
    await setGuestMode(false);
    if (!isFirebaseReady) return;
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Ignore if Google Sign-In wasn't initialized in this session
      }
    }
    await FirebaseAuth.instance.signOut();
  }

  void _ensureFirebaseReady() {
    if (!isPlatformSupported) {
      throw StateError(
        'Firebase Auth resmi berjalan di Android & Chrome. Untuk Linux Desktop gunakan Mode Tamu (SQLite lokal).',
      );
    }
    if (!isFirebaseReady) {
      throw StateError(
        'Firebase gagal diinisialisasi. Jalankan ./scripts/setup_debian_vscode.sh lalu coba lagi.',
      );
    }
  }

  String _mapGoogleError(String raw) {
    final upper = raw.toUpperCase();
    if (upper.contains('10') || upper.contains('DEVELOPER_ERROR')) {
      return 'SHA-1 debug laptop Anda belum terdaftar di Firebase Console. Jalankan ./scripts/setup_debian_vscode.sh untuk melihat SHA-1 Anda.';
    }
    if (upper.contains('NETWORK') || upper.contains('7')) {
      return 'Koneksi internet bermasalah saat menghubungi Google Play Services.';
    }
    return 'Gagal masuk dengan Google: $raw';
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan masuk.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Coba lagi saat online.';
      case 'popup-closed-by-user':
        return 'Jendela login Google ditutup sebelum selesai.';
      default:
        return e.message ?? 'Terjadi kesalahan autentikasi (${e.code}).';
    }
  }
}
