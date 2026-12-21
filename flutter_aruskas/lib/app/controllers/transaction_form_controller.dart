import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/transaction_model.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import 'auth_controller.dart';
import 'finance_controller.dart';

class TransactionFormController extends ChangeNotifier {
  TransactionFormController({
    required DatabaseService databaseService,
    required OcrService ocrService,
    required AuthController authController,
    required FinanceController financeController,
    TransactionModel? initialTransaction,
    bool openCameraOnStart = false,
  })  : _databaseService = databaseService,
        _ocrService = ocrService,
        _authController = authController,
        _financeController = financeController {
    if (initialTransaction != null) {
      editingId = initialTransaction.id;
      originalCreatedAt = initialTransaction.createdAt;
      type = initialTransaction.type;
      titleController.text = initialTransaction.title;
      amountController.text = initialTransaction.amount.toString();
      category = initialTransaction.category;
      transactionDate = initialTransaction.transactionDate;
      notesController.text = initialTransaction.notes;
      receiptImagePath = initialTransaction.receiptImagePath;
      ocrRawText = initialTransaction.ocrRawText;
    } else if (openCameraOnStart) {
      Future.microtask(() => pickAndScanReceipt(ImageSource.camera));
    }
  }

  final DatabaseService _databaseService;
  final OcrService _ocrService;
  final AuthController _authController;
  final FinanceController _financeController;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  int? editingId;
  int? originalCreatedAt;
  TransactionType type = TransactionType.expense;
  String category = ArusKasCategories.defaultFor(TransactionType.expense);
  int transactionDate = DateTime.now().millisecondsSinceEpoch;
  String? receiptImagePath;
  String? ocrRawText;
  bool isScanningOcr = false;
  String? ocrFeedback;
  String? titleError;
  String? amountError;
  bool isSaving = false;

  void setType(TransactionType nextType) {
    type = nextType;
    final allowed = ArusKasCategories.forType(nextType);
    if (!allowed.contains(category)) {
      category = allowed.first;
    }
    notifyListeners();
  }

  void setCategory(String nextCategory) {
    category = nextCategory;
    notifyListeners();
  }

  void setDate(DateTime date) {
    transactionDate = date.millisecondsSinceEpoch;
    notifyListeners();
  }

  void clearReceipt() {
    receiptImagePath = null;
    ocrRawText = null;
    ocrFeedback = null;
    notifyListeners();
  }

  Future<void> pickAndScanReceipt(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;

      isScanningOcr = true;
      ocrFeedback = null;
      type = TransactionType.expense;
      final allowed = ArusKasCategories.forType(type);
      if (!allowed.contains(category)) {
        category = allowed.first;
      }
      notifyListeners();

      final parsed = await _ocrService.scanReceiptFile(File(picked.path));
      if (parsed.merchantName.isNotEmpty) {
        titleController.text = parsed.merchantName;
        titleError = null;
      }
      if (parsed.totalAmount != null) {
        amountController.text = parsed.totalAmount.toString();
        amountError = null;
      }
      if (parsed.detectedDateMillis != null) {
        transactionDate = parsed.detectedDateMillis!;
      }
      if (ArusKasCategories.expenseCategories.contains(parsed.suggestedCategory)) {
        category = parsed.suggestedCategory;
      }

      receiptImagePath = parsed.savedImagePath;
      ocrRawText = parsed.rawText.isEmpty ? null : parsed.rawText;
      ocrFeedback = parsed.rawText.isEmpty
          ? 'Teks tidak terbaca jelas. Silakan isi nominal secara manual.'
          : 'Nota berhasil dipindai secara offline. Periksa nominal sebelum menyimpan.';
    } catch (e) {
      ocrFeedback = 'Gagal memindai gambar nota: $e';
    } finally {
      isScanningOcr = false;
      notifyListeners();
    }
  }

  Future<({bool saved, String? message})> saveTransaction() async {
    final trimmedTitle = titleController.text.trim();
    final digitsOnly = amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsedAmount = int.tryParse(digitsOnly) ?? 0;

    var hasError = false;
    if (trimmedTitle.isEmpty) {
      titleError = 'Judul atau nama merchant wajib diisi.';
      hasError = true;
    } else {
      titleError = null;
    }

    if (parsedAmount <= 0) {
      amountError = 'Masukkan nominal lebih dari Rp 0.';
      hasError = true;
    } else {
      amountError = null;
    }

    if (hasError) {
      notifyListeners();
      return (saved: false, message: null);
    }

    isSaving = true;
    notifyListeners();
    try {
      final model = TransactionModel(
        id: editingId,
        userId: _authController.activeUserId,
        type: type,
        title: trimmedTitle,
        amount: parsedAmount,
        category: category,
        transactionDate: transactionDate,
        notes: notesController.text.trim(),
        receiptImagePath: receiptImagePath,
        ocrRawText: ocrRawText,
        createdAt: originalCreatedAt ?? DateTime.now().millisecondsSinceEpoch,
      );

      await _databaseService.saveTransaction(model);
      await _financeController.loadTransactions();

      return (
        saved: true,
        message: editingId == null
            ? 'Transaksi berhasil disimpan ke database lokal.'
            : 'Transaksi berhasil diperbarui.',
      );
    } catch (e) {
      return (saved: false, message: 'Gagal menyimpan transaksi: $e');
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    notesController.dispose();
    super.dispose();
  }
}
