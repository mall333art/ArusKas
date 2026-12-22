import 'package:get/get.dart';

import '../bindings/shell_binding.dart';
import '../bindings/transaction_form_binding.dart';
import '../views/login_view.dart';
import '../views/register_view.dart';
import '../views/shell_view.dart';
import '../views/transaction_detail_view.dart';
import '../views/transaction_form_view.dart';
import 'app_routes.dart';

class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterView(),
    ),
    GetPage(
      name: Routes.shell,
      page: () => const ShellView(),
      binding: ShellBinding(),
    ),
    GetPage(
      name: Routes.transactionForm,
      page: () => const TransactionFormView(),
      binding: TransactionFormBinding(),
    ),
    GetPage(
      name: Routes.transactionDetail,
      page: () => const TransactionDetailView(),
      binding: ShellBinding(),
    ),
  ];
}
