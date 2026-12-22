import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import '../utils/platform_file_helper.dart';

class TransactionDetailView extends GetView<FinanceController> {
  const TransactionDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final tx = Get.arguments as TransactionModel;
    final isIncome = tx.type == TransactionType.income;
    final amountColor =
        isIncome ? AppTheme.emeraldPrimary : AppTheme.expenseCoral;
    final badgeBg =
        isIncome ? AppTheme.emeraldContainer : AppTheme.expenseContainer;
    final badgeFg =
        isIncome ? AppTheme.onEmeraldContainer : AppTheme.onExpenseContainer;

    final hasReceipt = localFileExists(tx.receiptImagePath);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          IconButton(
            onPressed: () {
              Get.back();
              Get.toNamed(Routes.transactionForm, arguments: tx);
            },
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Edit transaksi',
          ),
          IconButton(
            onPressed: () => _confirmDelete(tx),
            icon: const Icon(Icons.delete_rounded, color: AppTheme.expenseCoral),
            tooltip: 'Hapus transaksi',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          tx.type.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: badgeFg,
                          ),
                        ),
                      ),
                      if (tx.userId != 'local_guest')
                        Chip(
                          avatar: Icon(
                            tx.syncStatus == SyncStatus.synced
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_upload_outlined,
                            size: 16,
                          ),
                          label: Text(
                            tx.syncStatus.label,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${isIncome ? "+ " : "- "}${FormatUtils.formatRupiah(tx.amount)}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tx.title,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        ArusKasCategories.iconFor(tx.category),
                        size: 18,
                        color: AppTheme.emeraldPrimary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${tx.category} • ${FormatUtils.formatDateFull(tx.transactionDate)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (tx.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Catatan', style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(tx.notes, style: Theme.of(context).textTheme.bodyLarge),
                  ],
                ),
              ),
            ),
          ],
          if (hasReceipt) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bukti Nota Tersimpan',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => Get.dialog(
                        Dialog.fullscreen(
                          backgroundColor: Colors.black,
                          child: Stack(
                            children: [
                              Center(
                                child: InteractiveViewer(
                                  child: buildReceiptImageWidget(
                                    tx.receiptImagePath!,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 24,
                                right: 16,
                                child: IconButton(
                                  onPressed: () => Get.back(),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                  tooltip: 'Tutup pratinjau',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: buildReceiptImageWidget(
                          tx.receiptImagePath!,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if ((tx.ocrRawText ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              child: ExpansionTile(
                title: const Text('Teks Hasil OCR'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      tx.ocrRawText!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _confirmDelete(TransactionModel tx) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Transaksi dan foto nota terkait akan dihapus dari perangkat dan Cloud Firestore.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
              await controller.deleteTransaction(tx);
              Get.back();
            },
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.expenseCoral),
            ),
          ),
        ],
      ),
    );
  }
}
