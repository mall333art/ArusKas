import 'package:flutter/material.dart';

import '../models/transaction_model.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../utils/format_utils.dart';
import 'auth_controller.dart';

class FinanceController extends ChangeNotifier {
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

  int currentTabIndex = 0;
  bool isLoading = true;
  String? errorMessage;

  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;
  String searchQuery = '';
  TransactionType? typeFilter;
  String? categoryFilter;

  List<TransactionModel> allTransactions = <TransactionModel>[];

  Future<void> init() async {
    await loadTransactions();
  }

  void setTab(int index) {
    if (currentTabIndex == index) return;
    currentTabIndex = index;
    notifyListeners();
  }

  Future<void> loadTransactions() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final rows = await _databaseService.getTransactionsByUser(
        _authController.activeUserId,
      );
      allTransactions = rows;
    } catch (e) {
      errorMessage = 'Gagal memuat data transaksi lokal: $e';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void shiftMonth(int delta) {
    final next = DateTime(selectedYear, selectedMonth + delta, 1);
    selectedYear = next.year;
    selectedMonth = next.month;
    categoryFilter = null;
    notifyListeners();
  }

  void updateSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void updateTypeFilter(TransactionType? type) {
    typeFilter = type;
    categoryFilter = null;
    notifyListeners();
  }

  void updateCategoryFilter(String? category) {
    categoryFilter = category;
    notifyListeners();
  }

  List<TransactionModel> get monthlyTransactions {
    return allTransactions.where((item) {
      final dt = DateTime.fromMillisecondsSinceEpoch(item.transactionDate);
      return dt.year == selectedYear && dt.month == selectedMonth;
    }).toList();
  }

  List<TransactionModel> get filteredHistory {
    final q = searchQuery.trim().toLowerCase();
    final type = typeFilter;
    final category = categoryFilter;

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
    final daysInMonth = DateTime(selectedYear, selectedMonth + 1, 0).day;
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

  Future<({bool success, String message})> deleteTransaction(
    TransactionModel item,
  ) async {
    try {
      await _databaseService.deleteTransaction(item);
      await loadTransactions();
      return (
        success: true,
        message: 'Transaksi dihapus dari penyimpanan lokal.',
      );
    } catch (e) {
      return (
        success: false,
        message: 'Gagal menghapus transaksi: $e',
      );
    }
  }

  Future<String?> exportAndShareCsv(BuildContext context) async {
    final items = monthlyTransactions;
    if (items.isEmpty) {
      return 'Tidak ada transaksi pada bulan ini untuk diekspor.';
    }

    final monthLabel = FormatUtils.formatMonthYear(selectedYear, selectedMonth);
    final fileName = 'ArusKas_${monthLabel.replaceAll(' ', '_')}.csv';

    try {
      await _csvExportService.shareCsvReport(
        context: context,
        fileName: fileName,
        monthLabel: monthLabel,
        transactions: items,
      );
      return null;
    } catch (e) {
      return 'Gagal ekspor CSV: $e';
    }
  }
}
