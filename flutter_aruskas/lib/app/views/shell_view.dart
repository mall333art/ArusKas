import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/finance_controller.dart';
import '../routes/app_routes.dart';
import 'history_view.dart';
import 'home_view.dart';
import 'profile_view.dart';
import 'report_view.dart';

class ShellView extends GetView<FinanceController> {
  const ShellView({super.key});

  @override
  Widget build(BuildContext context) {
    const pages = <Widget>[
      HomeView(),
      HistoryView(),
      ReportView(),
      ProfileView(),
    ];

    return Obx(() {
      final index = controller.currentTabIndex.value;
      return Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: index,
            children: pages,
          ),
        ),
        floatingActionButton: index == 3
            ? null
            : FloatingActionButton(
                onPressed: () => Get.toNamed(AppRoutes.transactionForm),
                tooltip: 'Catat Transaksi',
                child: const Icon(Icons.add_rounded),
              ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: controller.setTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Laporan',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_circle_outlined),
              selectedIcon: Icon(Icons.account_circle_rounded),
              label: 'Akun',
            ),
          ],
        ),
      );
    });
  }
}
