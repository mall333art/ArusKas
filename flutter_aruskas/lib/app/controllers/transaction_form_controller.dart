import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../models/transaction_model.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import 'auth_controller.dart';
import 'finance_controller.dart';

class TransactionFormController extends GetxController {
  TransactionFormController({
    required DatabaseService databaseService,
    required OcrService ocrService,
    required AuthController authController,
    required FinanceController financeController,
  })  : _databaseService = databaseService,
        _ocrService = ocrService,
        _authController = authController,
        _financeController = financeController;

  final DatabaseService _databaseService;
  final OcrService _ocrService;
  final AuthController _authController;
  final FinanceController _financeController;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController titleController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  final RxnInt editingId = RxnInt();
  final RxnString editingRemoteId = RxnString();
  final RxnInt originalCreatedAt = RxnInt();
  final Rx<TransactionType> type = TransactionType.expense.obs;
  final RxString category =
      ArusKasCategories.defaultFor(TransactionType.expense).obs;
  final RxInt transactionDate = DateTime.now().millisecondsSinceEpoch.obs;
  final RxnString receiptImagePath = RxnString();
  final RxnString ocrRawText = RxnString();
  final RxBool isScanningOcr = false.obs;
  final RxnString ocrFeedback = RxnString();
  final RxnString titleError = RxnString();
  final RxnString amountError = RxnString();
  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is TransactionModel) {
      editingId.value = args.id;
      editingRemoteId.value = args.remoteId;
      originalCreatedAt.value = args.createdAt;
      type.value = args.type;
      titleController.text = args.title;
      amountController.text = args.amount.toString();
      category.value = args.category;
      transactionDate.value = args.transactionDate;
      notesController.text = args.notes;
      receiptImagePath.value = args.receiptImagePath;
      ocrRawText.value = args.ocrRawText;
    } else if (args is Map<String, dynamic> && args['openCamera'] == true) {
      Future.microtask(() => pickAndScanReceipt(ImageSource.camera));
    }
  }

  void setType(TransactionType nextType) {
    type.value = nextType;
    final allowed = ArusKasCategories.forType(nextType);
    if (!allowed.contains(category.value)) {
      category.value = allowed.first;
    }
  }

  void setCategory(String nextCategory) => category.value = nextCategory;

  void setDate(DateTime date) {
    transactionDate.value = date.millisecondsSinceEpoch;
  }

  void clearReceipt() {
    receiptImagePath.value = null;
    ocrRawText.value = null;
    ocrFeedback.value = null;
  }

  Future<void> pickAndScanReceipt(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 88,
      );
      if (picked == null) return;

      isScanningOcr.value = true;
      ocrFeedback.value = null;
      setType(TransactionType.expense);

      final parsed = await _ocrService.scanReceiptFile(picked.path);
      if (parsed.merchantName.isNotEmpty) {
        titleController.text = parsed.merchantName;
        titleError.value = null;
      }
      if (parsed.totalAmount != null) {
        amountController.text = parsed.totalAmount.toString();
        amountError.value = null;
      }
      if (parsed.detectedDateMillis != null) {
        transactionDate.value = parsed.detectedDateMillis!;
      }
      if (ArusKasCategories.expenseCategories.contains(parsed.suggestedCategory)) {
        category.value = parsed.suggestedCategory;
      }

      receiptImagePath.value = parsed.savedImagePath;
      ocrRawText.value = parsed.rawText.isEmpty ? null : parsed.rawText;
      if (!parsed.isOcrSupportedPlatform) {
        ocrFeedback.value =
            'OCR ML Kit hanya tersedia di Android/iOS. Silakan isi judul & nominal secara manual.';
      } else {
        ocrFeedback.value = parsed.rawText.isEmpty
            ? 'Teks tidak terbaca jelas. Silakan isi nominal secara manual.'
            : 'Nota berhasil dipindai secara offline. Periksa nominal sebelum menyimpan.';
      }
    } catch (e) {
      ocrFeedback.value = 'Gagal memindai gambar nota: $e';
    } finally {
      isScanningOcr.value = false;
    }
  }

  Future<void> saveTransaction() async {
    final trimmedTitle = titleController.text.trim();
    final digitsOnly = amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsedAmount = int.tryParse(digitsOnly) ?? 0;

    var hasError = false;
    if (trimmedTitle.isEmpty) {
      titleError.value = 'Judul atau nama merchant wajib diisi.';
      hasError = true;
    } else {
      titleError.value = null;
    }

    if (parsedAmount <= 0) {
      amountError.value = 'Masukkan nominal lebih dari Rp 0.';
      hasError = true;
    } else {
      amountError.value = null;
    }

    if (hasError) return;

    isSaving.value = true;
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final model = TransactionModel(
        id: editingId.value,
        remoteId: editingRemoteId.value,
        userId: _authController.activeUserId,
        type: type.value,
        title: trimmedTitle,
        amount: parsedAmount,
        category: category.value,
        transactionDate: transactionDate.value,
        notes: notesController.text.trim(),
        receiptImagePath: receiptImagePath.value,
        ocrRawText: ocrRawText.value,
        createdAt: originalCreatedAt.value ?? now,
        updatedAt: now,
        syncStatus: SyncStatus.pendingUpsert,
      );

      await _databaseService.saveTransaction(model);
      await _financeController.loadTransactions();
      if (!_authController.isGuest && _authController.isOnline) {
        await _financeController.syncWithFirestore(showFeedback: false);
      }

      Get.back();
      Get.snackbar(
        'Tersimpan',
        editingId.value == null
            ? 'Transaksi berhasil disimpan.'
            : 'Transaksi berhasil diperbarui.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal Menyimpan',
        '$e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    amountController.dispose();
    notesController.dispose();
    super.onClose();
  }
}
