import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction_model.dart';

class CsvExportService extends GetxService {
  static final DateFormat _csvDate = DateFormat('yyyy-MM-dd');

  String buildCsvContent(List<TransactionModel> transactions) {
    final buffer = StringBuffer();
    buffer.write('\uFEFF');
    buffer.writeln('Tanggal,Tipe,Judul,Kategori,Nominal (IDR),Catatan,Memiliki Nota');
    for (final tx in transactions) {
      final dateStr = _csvDate.format(DateTime.fromMillisecondsSinceEpoch(tx.transactionDate));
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

  Future<File> exportToTempFile(String fileName, List<TransactionModel> transactions) async {
    final dir = await getTemporaryDirectory();
    final filePath = p.join(dir.path, fileName);
    final file = File(filePath);
    await file.writeAsString(buildCsvContent(transactions), encoding: utf8);
    return file;
  }

  Future<void> shareCsvReport({
    required BuildContext context,
    required String fileName,
    required String monthLabel,
    required List<TransactionModel> transactions,
  }) async {
    final file = await exportToTempFile(fileName, transactions);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

    await SharePlus.instance.share(
      ShareParams(
        text: 'Laporan Keuangan ArusKas - $monthLabel',
        subject: 'Laporan $monthLabel',
        files: [XFile(file.path, mimeType: 'text/csv')],
        sharePositionOrigin: origin,
      ),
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
