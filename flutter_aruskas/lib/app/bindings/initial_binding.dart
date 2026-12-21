import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../controllers/transaction_form_controller.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<DatabaseService>(DatabaseService(), permanent: true);
    Get.put<OcrService>(OcrService(), permanent: true);
    Get.put<AuthService>(AuthService(), permanent: true);
    Get.put<CsvExportService>(CsvExportService(), permanent: true);
    Get.put<ConnectivityService>(ConnectivityService(), permanent: true);

    Get.put<AuthController>(
      AuthController(
        authService: Get.find<AuthService>(),
        databaseService: Get.find<DatabaseService>(),
        connectivityService: Get.find<ConnectivityService>(),
      ),
      permanent: true,
    );

    Get.put<FinanceController>(
      FinanceController(
        databaseService: Get.find<DatabaseService>(),
        csvExportService: Get.find<CsvExportService>(),
        authController: Get.find<AuthController>(),
      ),
      permanent: true,
    );
  }
}

class FormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<TransactionFormController>(
      () => TransactionFormController(
        databaseService: Get.find<DatabaseService>(),
        ocrService: Get.find<OcrService>(),
        authController: Get.find<AuthController>(),
        financeController: Get.find<FinanceController>(),
      ),
    );
  }
}
