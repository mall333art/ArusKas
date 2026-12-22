import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../controllers/transaction_form_controller.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';

class TransactionFormBinding extends Bindings {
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
