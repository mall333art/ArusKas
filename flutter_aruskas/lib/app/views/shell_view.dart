import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../services/connectivity_service.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import 'history_view.dart';
import 'home_view.dart';
import 'profile_view.dart';
import 'report_view.dart';
import 'transaction_detail_view.dart';
import 'transaction_form_view.dart';

class ShellView extends StatefulWidget {
  const ShellView({
    super.key,
    required this.financeController,
    required this.authController,
    required this.connectivityService,
    required this.databaseService,
    required this.ocrService,
  });

  final FinanceController financeController;
  final AuthController authController;
  final ConnectivityService connectivityService;
  final DatabaseService databaseService;
  final OcrService ocrService;

  @override
  State<ShellView> createState() => _ShellViewState();
}

class _ShellViewState extends State<ShellView> {
  @override
  void initState() {
    super.initState();
    widget.authController.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    final msg = widget.authController.statusMessage;
    if (msg != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        widget.authController.clearStatusMessage();
      });
    }
  }

  Future<void> _openTransactionForm({
    TransactionModel? transaction,
    bool openCameraOnStart = false,
  }) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => TransactionFormView(
          databaseService: widget.databaseService,
          ocrService: widget.ocrService,
          authController: widget.authController,
          financeController: widget.financeController,
          initialTransaction: transaction,
          openCameraOnStart: openCameraOnStart,
        ),
      ),
    );
    if (message != null && message.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _openTransactionDetail(TransactionModel tx) async {
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => TransactionDetailView(
          transaction: tx,
          financeController: widget.financeController,
          databaseService: widget.databaseService,
          ocrService: widget.ocrService,
          authController: widget.authController,
        ),
      ),
    );
    if (message != null && message.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeView(
        financeController: widget.financeController,
        authController: widget.authController,
        connectivityService: widget.connectivityService,
        onOpenForm: ({bool openCamera = false}) =>
            _openTransactionForm(openCameraOnStart: openCamera),
        onOpenDetail: _openTransactionDetail,
      ),
      HistoryView(
        financeController: widget.financeController,
        onOpenDetail: _openTransactionDetail,
      ),
      ReportView(
        financeController: widget.financeController,
      ),
      ProfileView(
        financeController: widget.financeController,
        authController: widget.authController,
        connectivityService: widget.connectivityService,
      ),
    ];

    return ListenableBuilder(
      listenable: widget.financeController,
      builder: (context, _) {
        final index = widget.financeController.currentTabIndex;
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
                  onPressed: () => _openTransactionForm(),
                  tooltip: 'Catat Transaksi',
                  child: const Icon(Icons.add_rounded),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: widget.financeController.setTab,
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
      },
    );
  }
}
