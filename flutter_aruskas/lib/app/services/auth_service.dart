import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService extends GetxService {
  bool _googleSignInInitialized = false;

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  User? get currentUser => isFirebaseReady ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> authStateChanges() {
    if (!isFirebaseReady) {
      return Stream<User?>.value(null);
    }
    return FirebaseAuth.instance.authStateChanges();
  }

  Future<UserCredential?> signInWithGoogle() async {
    if (!isFirebaseReady) {
      throw StateError(
        'Firebase belum dikonfigurasi. Jalankan flutterfire configure terlebih dahulu.',
      );
    }

    if (!_googleSignInInitialized) {
      await GoogleSignIn.instance.initialize();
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

    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (!isFirebaseReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Ignore if Google Sign-In wasn't initialized in this offline session
    }
    await FirebaseAuth.instance.signOut();
  }
}
