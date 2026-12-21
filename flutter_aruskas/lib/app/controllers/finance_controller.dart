import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/transaction_model.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../utils/format_utils.dart';
import 'auth_controller.dart';

class FinanceController extends GetxController {
  FinanceController({
    required DatabaseService databaseService,
    required CsvExportService csvExportService,
    required AuthController authController,
  })  : _databaseService = databaseService,
        _csvExportService = csvExportService,
        _authController = authController;

  final DatabaseService _databaseService;
  final CsvExportService _csvExportService;
  final AuthController _authController;

  final RxInt currentTabIndex = 0.obs;
  final RxBool isLoading = true.obs;
  final RxnString errorMessage = RxnString();

  final RxInt selectedYear = DateTime.now().year.obs;
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxString searchQuery = ''.obs;
  final Rxn<TransactionType> typeFilter = Rxn<TransactionType>();
  final RxnString categoryFilter = RxnString();

  final RxList<TransactionModel> allTransactions = <TransactionModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadTransactions();
  }

  void setTab(int index) {
    currentTabIndex.value = index;
  }

  Future<void> loadTransactions() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final rows = await _databaseService.getTransactionsByUser(
        _authController.activeUserId,
      );
      allTransactions.assignAll(rows);
    } catch (e) {
      errorMessage.value = 'Gagal memuat data transaksi lokal: $e';
    } finally {
      isLoading.value = false;
    }
  }

  void shiftMonth(int delta) {
    final next = DateTime(selectedYear.value, selectedMonth.value + delta, 1);
    selectedYear.value = next.year;
    selectedMonth.value = next.month;
    categoryFilter.value = null;
  }

  void updateSearchQuery(String query) => searchQuery.value = query;

  void updateTypeFilter(TransactionType? type) {
    typeFilter.value = type;
    categoryFilter.value = null;
  }

  void updateCategoryFilter(String? category) {
    categoryFilter.value = category;
  }

  List<TransactionModel> get monthlyTransactions {
    return allTransactions.where((item) {
      final dt = DateTime.fromMillisecondsSinceEpoch(item.transactionDate);
      return dt.year == selectedYear.value && dt.month == selectedMonth.value;
    }).toList();
  }

  List<TransactionModel> get filteredHistory {
    final q = searchQuery.value.trim().toLowerCase();
    final type = typeFilter.value;
    final category = categoryFilter.value;

    return monthlyTransactions.where((item) {
      final matchType = type == null || item.type == type;
      final matchCat = category == null || item.category == category;
      final matchQuery = q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q) ||
          item.notes.toLowerCase().contains(q);
      return matchType && matchCat && matchQuery;
    }).toList();
  }

  int get totalIncome => monthlyTransactions
      .where((e) => e.type == TransactionType.income)
      .fold(0, (sum, e) => sum + e.amount);

  int get totalExpense => monthlyTransactions
      .where((e) => e.type == TransactionType.expense)
      .fold(0, (sum, e) => sum + e.amount);

  int get netBalance => totalIncome - totalExpense;

  int get totalReceiptsCount => allTransactions
      .where((e) => (e.receiptImagePath ?? '').isNotEmpty)
      .length;

  List<CategorySummary> get expenseByCategory {
    final totalExp = totalExpense;
    final grouped = <String, int>{};
    for (final tx in monthlyTransactions.where((e) => e.type == TransactionType.expense)) {
      grouped[tx.category] = (grouped[tx.category] ?? 0) + tx.amount;
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.map((e) {
      final pct = totalExp > 0 ? e.value / totalExp : 0.0;
      return CategorySummary(
        category: e.key,
        totalAmount: e.value,
        percentage: pct,
      );
    }).toList();
  }

  List<DailyCashflowPoint> get dailyCashflow {
    final daysInMonth = DateTime(selectedYear.value, selectedMonth.value + 1, 0).day;
    final byDay = <int, List<TransactionModel>>{};
    for (final tx in monthlyTransactions) {
      final day = DateTime.fromMillisecondsSinceEpoch(tx.transactionDate).day;
      byDay.putIfAbsent(day, () => []).add(tx);
    }

    return List.generate(daysInMonth, (index) {
      final day = index + 1;
      final items = byDay[day] ?? const <TransactionModel>[];
      final inc = items
          .where((e) => e.type == TransactionType.income)
          .fold(0, (s, e) => s + e.amount);
      final exp = items
          .where((e) => e.type == TransactionType.expense)
          .fold(0, (s, e) => s + e.amount);
      return DailyCashflowPoint(day: day, income: inc, expense: exp);
    });
  }

  Future<void> deleteTransaction(TransactionModel item) async {
    try {
      await _databaseService.deleteTransaction(item);
      await loadTransactions();
      Get.snackbar(
        'Dihapus',
        'Transaksi dihapus dari penyimpanan lokal.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Menghapus',
        '$e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> exportAndShareCsv(BuildContext context) async {
    final items = monthlyTransactions;
    if (items.isEmpty) {
      Get.snackbar(
        'Data Kosong',
        'Tidak ada transaksi pada bulan ini untuk diekspor.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final monthLabel = FormatUtils.formatMonthYear(
      selectedYear.value,
      selectedMonth.value,
    );
    final fileName = 'ArusKas_${monthLabel.replaceAll(' ', '_')}.csv';

    try {
      await _csvExportService.shareCsvReport(
        context: context,
        fileName: fileName,
        monthLabel: monthLabel,
        transactions: items,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Ekspor CSV',
        '$e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}
