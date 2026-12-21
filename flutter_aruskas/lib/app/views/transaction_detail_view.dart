import 'dart:io';

import 'package:flutter/material.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import '../theme/app_theme.dart';
import '../utils/format_utils.dart';
import 'transaction_form_view.dart';

class TransactionDetailView extends StatelessWidget {
  const TransactionDetailView({
    super.key,
    required this.transaction,
    required this.financeController,
    required this.databaseService,
    required this.ocrService,
    required this.authController,
  });

  final TransactionModel transaction;
  final FinanceController financeController;
  final DatabaseService databaseService;
  final OcrService ocrService;
  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    final isIncome = tx.type == TransactionType.income;
    final amountColor =
        isIncome ? AppTheme.emeraldPrimary : AppTheme.expenseCoral;
    final badgeBg =
        isIncome ? AppTheme.emeraldContainer : AppTheme.expenseContainer;
    final badgeFg =
        isIncome ? AppTheme.onEmeraldContainer : AppTheme.onExpenseContainer;

    final hasReceipt = (tx.receiptImagePath ?? '').isNotEmpty &&
        File(tx.receiptImagePath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).pushReplacement<String, void>(
                MaterialPageRoute(
                  builder: (_) => TransactionFormView(
                    databaseService: databaseService,
                    ocrService: ocrService,
                    authController: authController,
                    financeController: financeController,
                    initialTransaction: tx,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Edit transaksi',
          ),
          IconButton(
            onPressed: () => _confirmDelete(context, tx),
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
                    Text(
                      'Catatan',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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
                      onTap: () => showDialog<void>(
                        context: context,
                        builder: (dialogContext) => Dialog.fullscreen(
                          backgroundColor: Colors.black,
                          child: Stack(
                            children: [
                              Center(
                                child: InteractiveViewer(
                                  child: Image.file(File(tx.receiptImagePath!)),
                                ),
                              ),
                              Positioned(
                                top: 24,
                                right: 16,
                                child: IconButton(
                                  onPressed: () =>
                                      Navigator.of(dialogContext).pop(),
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
                        child: Image.file(
                          File(tx.receiptImagePath!),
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

  Future<void> _confirmDelete(BuildContext context, TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Transaksi dan foto nota terkait akan dihapus permanen dari penyimpanan lokal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppTheme.expenseCoral),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final result = await financeController.deleteTransaction(tx);
      if (context.mounted) {
        Navigator.of(context).pop(result.message);
      }
    }
  }
}
