import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/ocr_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<DatabaseService>(DatabaseService(), permanent: true);
    Get.put<FirestoreService>(FirestoreService(), permanent: true);
    Get.put<AuthService>(AuthService(), permanent: true);
    Get.put<OcrService>(OcrService(), permanent: true);
    Get.put<NotificationService>(NotificationService(), permanent: true);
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
  }
}
