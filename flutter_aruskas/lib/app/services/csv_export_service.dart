import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../models/transaction_model.dart';
import '../utils/platform_file_helper.dart';

class CsvExportService extends GetxService {
  static final DateFormat _csvDate = DateFormat('yyyy-MM-dd');

  String buildCsvContent(List<TransactionModel> transactions) {
    final buffer = StringBuffer();
    buffer.write('\uFEFF');
    buffer.writeln('Tanggal,Tipe,Judul,Kategori,Nominal (IDR),Catatan,Memiliki Nota');
    for (final tx in transactions) {
      final dateStr =
          _csvDate.format(DateTime.fromMillisecondsSinceEpoch(tx.transactionDate));
      final hasReceipt = (tx.receiptImagePath ?? '').isNotEmpty ? 'Ya' : 'Tidak';
      buffer.write('${_escape(dateStr)},');
      buffer.write('${_escape(tx.type.label)},');
      buffer.write('${_escape(tx.title)},');
      buffer.write('${_escape(tx.category)},');
      buffer.write('${tx.amount},');
      buffer.write('${_escape(tx.notes)},');
      buffer.writeln(_escape(hasReceipt));
    }
    return buffer.toString();
  }

  Future<void> shareCsvReport({
    required BuildContext context,
    required String fileName,
    required String monthLabel,
    required List<TransactionModel> transactions,
  }) async {
    final content = buildCsvContent(transactions);
    await shareCsvPayload(
      context: context,
      fileName: fileName,
      monthLabel: monthLabel,
      csvContent: content,
    );
  }

  String _escape(String value) {
    final sanitized = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (sanitized.contains(',') || sanitized.contains('"') || sanitized.contains(';')) {
      return '"${sanitized.replaceAll('"', '""')}"';
    }
    return sanitized;
  }
}
