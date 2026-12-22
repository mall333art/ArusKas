import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/bindings/initial_binding.dart';
import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/theme/app_theme.dart';
import 'app/utils/platform_db_init.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await initPlatformDatabaseFactory();

  var hasFirebaseUser = false;
  if (DefaultFirebaseOptions.isSupportedPlatform) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      hasFirebaseUser = FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      // Tetap bisa berjalan dalam mode lokal apabila konfigurasi belum lengkap
    }
  }

  final prefs = await SharedPreferences.getInstance();
  final hasGuestSession = prefs.getBool('aruskas_guest_mode') ?? false;
  final initialRoute =
      (hasFirebaseUser || hasGuestSession) ? Routes.shell : Routes.login;

  runApp(ArusKasApp(initialRoute: initialRoute));
}

class ArusKasApp extends StatelessWidget {
  const ArusKasApp({super.key, required this.initialRoute});

  final String initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ArusKas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      initialBinding: InitialBinding(),
      initialRoute: initialRoute,
      getPages: AppPages.pages,
    );
  }
}
