import 'package:aruskas_flutter/app/models/transaction_model.dart';
import 'package:aruskas_flutter/app/services/csv_export_service.dart';
import 'package:aruskas_flutter/app/services/ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OcrService.parseReceiptText', () {
    final ocrService = OcrService();

    test('extracts merchant, total, date, and retail category accurately', () {
      const sampleReceipt = '''
        INDOMARET SUDIRMAN
        JL. JEND. SUDIRMAN NO 12
        18/05/2025 14:30
        ROTI COKLAT       12.000
        AIR MINERAL        5.000
        TOTAL BAYAR    Rp 17.000
        TUNAI             20.000
        KEMBALI            3.000
      ''';

      final parsed = ocrService.parseReceiptText(
        sampleReceipt,
        '/tmp/nota_test.jpg',
      );

      expect(parsed.merchantName, 'INDOMARET SUDIRMAN');
      expect(parsed.totalAmount, 17000);
      expect(parsed.suggestedCategory, 'Belanja');
      expect(parsed.detectedDateMillis, isNotNull);

      final parsedDate = DateTime.fromMillisecondsSinceEpoch(
        parsed.detectedDateMillis!,
      );
      expect(parsedDate.year, 2025);
      expect(parsedDate.month, 5);
      expect(parsedDate.day, 18);
    });

    test('detects food & drink category when dining keywords dominate', () {
      const cafeReceipt = '''
        KOPI KENANGAN
        TANGGAL 02-06-2025
        ES KOPI SUSU    22.000
        GRAND TOTAL     22.000
      ''';

      final parsed = ocrService.parseReceiptText(cafeReceipt, '');
      expect(parsed.merchantName, 'KOPI KENANGAN');
      expect(parsed.totalAmount, 22000);
      expect(parsed.suggestedCategory, 'Makan & Minum');
    });
  });

  group('CsvExportService.buildCsvContent', () {
    final csvService = CsvExportService();

    test('formats UTF-8 BOM header and escapes commas and quotes properly', () {
      final tx = TransactionModel(
        id: 1,
        userId: 'local_guest',
        type: TransactionType.expense,
        title: 'Warung "Sederhana", Jakarta',
        amount: 35000,
        category: 'Makan & Minum',
        transactionDate: DateTime(2025, 5, 18).millisecondsSinceEpoch,
        notes: 'Makan siang\nbersama tim',
        receiptImagePath: '/tmp/nota.jpg',
        createdAt: DateTime(2025, 5, 18).millisecondsSinceEpoch,
      );

      final csv = csvService.buildCsvContent([tx]);

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(
        csv,
        contains(
          'Tanggal,Tipe,Judul,Kategori,Nominal (IDR),Catatan,Memiliki Nota',
        ),
      );
      expect(
        csv,
        contains(
          '2025-05-18,Pengeluaran,"Warung ""Sederhana"", Jakarta",Makan & Minum,35000,Makan siang bersama tim,Ya',
        ),
      );
    });
  });
}
