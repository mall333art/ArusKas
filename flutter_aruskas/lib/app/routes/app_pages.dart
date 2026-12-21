import 'package:get/get.dart';

import '../bindings/initial_binding.dart';
import '../views/shell_view.dart';
import '../views/transaction_detail_view.dart';
import '../views/transaction_form_view.dart';
import 'app_routes.dart';

class AppPages {
  static const String initial = AppRoutes.shell;

  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.shell,
      page: () => const ShellView(),
      binding: InitialBinding(),
    ),
    GetPage(
      name: AppRoutes.transactionForm,
      page: () => const TransactionFormView(),
      binding: FormBinding(),
    ),
    GetPage(
      name: AppRoutes.transactionDetail,
      page: () => const TransactionDetailView(),
    ),
  ];
}
