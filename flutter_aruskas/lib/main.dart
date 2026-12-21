import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/controllers/auth_controller.dart';
import 'app/controllers/finance_controller.dart';
import 'app/services/auth_service.dart';
import 'app/services/connectivity_service.dart';
import 'app/services/csv_export_service.dart';
import 'app/services/database_service.dart';
import 'app/services/ocr_service.dart';
import 'app/theme/app_theme.dart';
import 'app/views/shell_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  // Initialize Firebase safely if configured via FlutterFire / google-services.json;
  // offline no-login mode remains fully functional even before Firebase setup.
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase optional until configured locally
  }

  runApp(const ArusKasApp());
}

class ArusKasApp extends StatefulWidget {
  const ArusKasApp({super.key});

  @override
  State<ArusKasApp> createState() => _ArusKasAppState();
}

class _ArusKasAppState extends State<ArusKasApp> {
  late final DatabaseService _databaseService;
  late final OcrService _ocrService;
  late final AuthService _authService;
  late final CsvExportService _csvExportService;
  late final ConnectivityService _connectivityService;
  late final AuthController _authController;
  late final FinanceController _financeController;

  @override
  void initState() {
    super.initState();
    _databaseService = DatabaseService();
    _ocrService = OcrService();
    _authService = AuthService();
    _csvExportService = CsvExportService();
    _connectivityService = ConnectivityService();
    _authController = AuthController(
      authService: _authService,
      databaseService: _databaseService,
      connectivityService: _connectivityService,
    );
    _financeController = FinanceController(
      databaseService: _databaseService,
      csvExportService: _csvExportService,
      authController: _authController,
    );

    _authController.attachSessionListener(({bool resetToHome = false}) async {
      if (resetToHome) {
        _financeController.setTab(0);
      }
      await _financeController.loadTransactions();
    });

    _connectivityService.init();
    _authController.init();
    _financeController.init();
  }

  @override
  void dispose() {
    _financeController.dispose();
    _authController.dispose();
    _connectivityService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ArusKas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: ShellView(
        financeController: _financeController,
        authController: _authController,
        connectivityService: _connectivityService,
        databaseService: _databaseService,
        ocrService: _ocrService,
      ),
    );
  }
}
