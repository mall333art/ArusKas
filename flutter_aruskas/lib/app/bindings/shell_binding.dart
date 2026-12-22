import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../services/connectivity_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<FinanceController>()) {
      Get.put<FinanceController>(
        FinanceController(
          databaseService: Get.find<DatabaseService>(),
          firestoreService: Get.find<FirestoreService>(),
          csvExportService: Get.find<CsvExportService>(),
          notificationService: Get.find<NotificationService>(),
          connectivityService: Get.find<ConnectivityService>(),
          authController: Get.find<AuthController>(),
        ),
      );
    }
  }
}
