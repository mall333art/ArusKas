import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/transaction_model.dart';
import '../services/connectivity_service.dart';
import '../services/csv_export_service.dart';
import '../services/database_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/format_utils.dart';
import 'auth_controller.dart';

class FinanceController extends GetxController {
  FinanceController({
    required DatabaseService databaseService,
    required FirestoreService firestoreService,
    required CsvExportService csvExportService,
    required NotificationService notificationService,
    required ConnectivityService connectivityService,
    required AuthController authController,
  })  : _databaseService = databaseService,
        _firestoreService = firestoreService,
        _csvExportService = csvExportService,
        _notificationService = notificationService,
        _connectivityService = connectivityService,
        _authController = authController;

  final DatabaseService _databaseService;
  final FirestoreService _firestoreService;
  final CsvExportService _csvExportService;
  final NotificationService _notificationService;
  final ConnectivityService _connectivityService;
  final AuthController _authController;

  final RxInt currentTabIndex = 0.obs;
  final RxBool isLoading = true.obs;
  final RxBool isSyncing = false.obs;
  final RxnString errorMessage = RxnString();
  final RxnString lastSyncMessage = RxnString();

  final RxInt selectedYear = DateTime.now().year.obs;
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxString searchQuery = ''.obs;
  final Rxn<TransactionType> typeFilter = Rxn<TransactionType>();
  final RxnString categoryFilter = RxnString();

  final RxBool reminderEnabled = false.obs;
  final RxInt reminderHour = 20.obs;
  final RxInt reminderMinute = 0.obs;

  final RxList<TransactionModel> allTransactions = <TransactionModel>[].obs;

  Worker? _connectivityWorker;

  @override
  void onInit() {
    super.onInit();
    _initReminderState();
    _connectivityWorker = ever<bool>(_connectivityService.isOnline, (online) {
      if (online && !_authController.isGuest) {
        syncWithFirestore(showFeedback: false);
      }
    });
    loadTransactions().then((_) {
      if (_connectivityService.isOnline.value && !_authController.isGuest) {
        syncWithFirestore(showFeedback: false);
      }
    });
  }

  Future<void> _initReminderState() async {
    await _notificationService.init();
    final prefs = await _notificationService.loadPreferences();
    reminderEnabled.value = prefs.enabled;
    reminderHour.value = prefs.hour;
    reminderMinute.value = prefs.minute;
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

  Future<void> syncWithFirestore({bool showFeedback = true}) async {
    final uid = _authController.activeUserId;
    if (uid == DatabaseService.localGuestUserId) {
      if (showFeedback) {
        Get.snackbar(
          'Mode Tamu',
          'Masuk dengan akun Email atau Google di tab Akun untuk sinkronisasi cloud.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return;
    }
    if (!_firestoreService.isReady) {
      if (showFeedback) {
        Get.snackbar(
          'Firebase Belum Siap',
          'Konfigurasi google-services.json belum tersedia; data tetap aman di SQLite.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return;
    }
    if (!_connectivityService.isOnline.value) {
      if (showFeedback) {
        Get.snackbar(
          'Sedang Offline',
          'Perubahan disimpan di SQLite dan akan disinkronkan saat online.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return;
    }
    if (isSyncing.value) return;

    isSyncing.value = true;
    try {
      final pending = await _databaseService.getPendingSyncTransactions(uid);
      for (final item in pending) {
        if (item.syncStatus == SyncStatus.pendingDelete) {
          if ((item.remoteId ?? '').isNotEmpty) {
            await _firestoreService.deleteTransaction(uid, item.remoteId!);
          }
          if (item.id != null) {
            await _databaseService.hardDeleteById(item.id!);
          }
        } else if (item.syncStatus == SyncStatus.pendingUpsert) {
          if ((item.remoteId ?? '').isEmpty) {
            final newRemoteId =
                await _firestoreService.createTransaction(uid, item);
            if (item.id != null) {
              await _databaseService.updateSyncState(
                id: item.id!,
                remoteId: newRemoteId,
                syncStatus: SyncStatus.synced,
              );
            }
          } else {
            await _firestoreService.updateTransaction(uid, item);
            if (item.id != null) {
              await _databaseService.updateSyncState(
                id: item.id!,
                syncStatus: SyncStatus.synced,
              );
            }
          }
        }
      }

      final remoteItems = await _firestoreService.fetchTransactions(uid);
      for (final remote in remoteItems) {
        await _databaseService.upsertFromFirestore(remote);
      }

      await loadTransactions();
      lastSyncMessage.value = 'Tersinkron ke Firestore';
      if (showFeedback) {
        Get.snackbar(
          'Sinkronisasi Berhasil',
          'Data SQLite dan Cloud Firestore telah diperbarui.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      lastSyncMessage.value = 'Sinkronisasi gagal: $e';
      if (showFeedback) {
        Get.snackbar(
          'Sinkronisasi Gagal',
          '$e',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } finally {
      isSyncing.value = false;
    }
  }

  Future<void> toggleDailyReminder(bool enabled) async {
    if (!_notificationService.isSupported) {
      reminderEnabled.value = false;
      Get.snackbar(
        'Khusus Android / Desktop',
        'Notifikasi lokal tersedia pada Android & Linux Desktop.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    if (enabled) {
      final granted = await _notificationService.requestPermission();
      if (!granted) {
        reminderEnabled.value = false;
        Get.snackbar(
          'Izin Notifikasi Ditolak',
          'Aktifkan izin notifikasi di pengaturan perangkat agar pengingat berjalan.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
      await _notificationService.scheduleDailyReminder(
        hour: reminderHour.value,
        minute: reminderMinute.value,
      );
      reminderEnabled.value = true;
      Get.snackbar(
        'Pengingat Aktif',
        'Pengingat harian dijadwalkan pukul $formattedReminderTime.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      await _notificationService.cancelDailyReminder();
      reminderEnabled.value = false;
      Get.snackbar(
        'Pengingat Dimatikan',
        'Jadwal pengingat harian telah dibatalkan.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> updateReminderTime(TimeOfDay time) async {
    if (!_notificationService.isSupported) {
      Get.snackbar(
        'Khusus Android / Desktop',
        'Pengaturan jam pengingat tersedia pada Android & Linux Desktop.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    reminderHour.value = time.hour;
    reminderMinute.value = time.minute;
    final granted = await _notificationService.requestPermission();
    if (!granted) return;

    await _notificationService.scheduleDailyReminder(
      hour: time.hour,
      minute: time.minute,
    );
    reminderEnabled.value = true;
    Get.snackbar(
      'Jam Pengingat Diperbarui',
      'Pengingat harian dijadwalkan pukul $formattedReminderTime.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> sendTestNotification() async {
    if (!_notificationService.isSupported) {
      Get.snackbar(
        'Khusus Android / Desktop',
        'Uji notifikasi lokal tersedia pada Android & Linux Desktop.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    final granted = await _notificationService.requestPermission();
    if (!granted) {
      Get.snackbar(
        'Izin Notifikasi Ditolak',
        'Berikan izin notifikasi terlebih dahulu.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    await _notificationService.showTestNotification();
  }

  String get formattedReminderTime {
    final hh = reminderHour.value.toString().padLeft(2, '0');
    final mm = reminderMinute.value.toString().padLeft(2, '0');
    return '$hh:$mm';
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

  int get pendingSyncCount =>
      allTransactions.where((e) => e.syncStatus != SyncStatus.synced).length;

  List<CategorySummary> get expenseByCategory =>
      _summarizeByCategory(TransactionType.expense, totalExpense);

  List<CategorySummary> get incomeByCategory =>
      _summarizeByCategory(TransactionType.income, totalIncome);

  List<CategorySummary> _summarizeByCategory(TransactionType type, int total) {
    final grouped = <String, int>{};
    for (final tx in monthlyTransactions.where((e) => e.type == type)) {
      final raw = tx.category.trim();
      final category = raw.isEmpty ? 'Lainnya' : raw;
      grouped[category] = (grouped[category] ?? 0) + tx.amount;
    }
    final entries = grouped.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.map((e) {
      final pct = total > 0 ? e.value / total : 0.0;
      return CategorySummary(
        category: e.key,
        totalAmount: e.value,
        percentage: pct,
      );
    }).toList();
  }

  List<DailyCashflowPoint> get dailyCashflow {
    final daysInMonth =
        DateTime(selectedYear.value, selectedMonth.value + 1, 0).day;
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
      await _databaseService.markOrDeleteTransaction(item);
      await loadTransactions();
      if (_connectivityService.isOnline.value && !_authController.isGuest) {
        await syncWithFirestore(showFeedback: false);
      }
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

  @override
  void onClose() {
    _connectivityWorker?.dispose();
    super.onClose();
  }
}
