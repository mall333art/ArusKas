import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static const String googleWebClientId =
      '316374978136-fg21pl5cctgbeffoducenk0unsj9j40g.apps.googleusercontent.com';

  static const String firestoreDatabaseId =
      'ai-studio-android-aruskas-01242624-ba06-4eb1-9fa4-08c9747f6845';

  static bool get isSupportedPlatform {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return true;
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return android;
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'Firebase SDK resmi belum mendukung Linux/Windows Desktop. Aplikasi tetap berjalan dalam Mode SQLite Lokal.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAeHDi0Q1OB_mtq_o72qIlwOW7MJBHgEfs',
    appId: '1:316374978136:android:84e5549ff173832de9442d',
    messagingSenderId: '316374978136',
    projectId: 'ai-studio-applet-webapp-1d902',
    storageBucket: 'ai-studio-applet-webapp-1d902.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAeHDi0Q1OB_mtq_o72qIlwOW7MJBHgEfs',
    appId: '1:316374978136:android:84e5549ff173832de9442d',
    messagingSenderId: '316374978136',
    projectId: 'ai-studio-applet-webapp-1d902',
    authDomain: 'ai-studio-applet-webapp-1d902.firebaseapp.com',
    storageBucket: 'ai-studio-applet-webapp-1d902.firebasestorage.app',
  );
}
