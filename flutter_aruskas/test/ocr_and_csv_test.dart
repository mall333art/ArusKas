import 'package:aruskas_flutter/app/models/transaction_model.dart';
import 'package:aruskas_flutter/app/services/csv_export_service.dart';
import 'package:aruskas_flutter/app/services/ocr_service.dart';
import 'package:aruskas_flutter/firebase_options.dart';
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

  group('TransactionModel & Firebase Config', () {
    test('round-trips SQLite map and builds Firestore payload cleanly', () {
      final now = DateTime(2026, 5, 20, 10, 30).millisecondsSinceEpoch;
      final model = TransactionModel(
        id: 7,
        remoteId: 'doc_abc123',
        userId: 'uid_user_1',
        type: TransactionType.income,
        title: 'Gaji Bulanan',
        amount: 5500000,
        category: 'Gaji',
        transactionDate: now,
        notes: 'Transfer bank',
        createdAt: now,
        updatedAt: now,
        syncStatus: SyncStatus.synced,
      );

      final restored = TransactionModel.fromMap(model.toMap());
      expect(restored.id, 7);
      expect(restored.remoteId, 'doc_abc123');
      expect(restored.userId, 'uid_user_1');
      expect(restored.type, TransactionType.income);
      expect(restored.syncStatus, SyncStatus.synced);

      final firestoreMap = model.toFirestore();
      expect(firestoreMap['title'], 'Gaji Bulanan');
      expect(firestoreMap['amount'], 5500000);
      expect(firestoreMap['hasReceipt'], false);
    });

    test('provides pre-wired Google Web Client ID and Firestore Database ID', () {
      expect(DefaultFirebaseOptions.googleWebClientId, isNotEmpty);
      expect(DefaultFirebaseOptions.firestoreDatabaseId, isNotEmpty);
      expect(DefaultFirebaseOptions.android.projectId, 'ai-studio-applet-webapp-1d902');
    });
  });
}
