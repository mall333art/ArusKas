import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../utils/platform_file_helper.dart';

class ParsedReceiptResult {
  const ParsedReceiptResult({
    required this.merchantName,
    required this.totalAmount,
    required this.detectedDateMillis,
    required this.suggestedCategory,
    required this.savedImagePath,
    required this.rawText,
    this.isOcrSupportedPlatform = true,
  });

  final String merchantName;
  final int? totalAmount;
  final int? detectedDateMillis;
  final String suggestedCategory;
  final String savedImagePath;
  final String rawText;
  final bool isOcrSupportedPlatform;
}

class OcrService extends GetxService {
  bool get isOcrSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<ParsedReceiptResult> scanReceiptFile(String sourcePath) async {
    final savedPath = await copyReceiptToAppDir(sourcePath);

    if (!isOcrSupported) {
      return ParsedReceiptResult(
        merchantName: '',
        totalAmount: null,
        detectedDateMillis: null,
        suggestedCategory: 'Lainnya',
        savedImagePath: savedPath,
        rawText: '',
        isOcrSupportedPlatform: false,
      );
    }

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFilePath(savedPath);
      final recognized = await recognizer.processImage(inputImage);
      final rawText = recognized.text.trim();
      return parseReceiptText(rawText, savedPath);
    } finally {
      await recognizer.close();
    }
  }

  ParsedReceiptResult parseReceiptText(String rawText, String savedImagePath) {
    final lines = rawText
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return ParsedReceiptResult(
      merchantName: _extractMerchantName(lines),
      totalAmount: _extractTotalAmount(lines),
      detectedDateMillis: _extractDateMillis(rawText),
      suggestedCategory: _suggestCategory(rawText),
      savedImagePath: savedImagePath,
      rawText: rawText,
    );
  }

  String _extractMerchantName(List<String> lines) {
    const ignoredPrefixes = [
      'STRUK',
      'NOTA',
      'RECEIPT',
      'INVOICE',
      'TERIMA KASIH',
      'THANK YOU',
      'JL.',
      'JLN',
      'TELP',
      'HP',
      'NPWP',
      'TGL',
      'TANGGAL',
      'KASIR',
      'NO.',
    ];

    for (final line in lines.take(6)) {
      final upper = line.toUpperCase();
      final letterCount = RegExp(r'[A-Za-z]').allMatches(line).length;
      final digitCount = RegExp(r'\d').allMatches(line).length;
      final isIgnored = ignoredPrefixes.any(upper.startsWith);
      if (letterCount >= 3 &&
          digitCount <= letterCount &&
          !upper.startsWith('RP') &&
          !isIgnored) {
        return line.length > 45 ? line.substring(0, 45) : line;
      }
    }
    return '';
  }

  int? _extractTotalAmount(List<String> lines) {
    const primaryTotalKeywords = [
      'GRAND TOTAL',
      'TOTAL BAYAR',
      'TOTAL BELANJA',
      'TOTAL TAGIHAN',
      'TOTAL',
      'JUMLAH BAYAR',
      'JUMLAH',
    ];
    const secondaryKeywords = ['SUBTOTAL', 'BAYAR', 'QRIS', 'DEBIT', 'TUNAI'];
    const excludeKeywords = ['KEMBALI', 'CHANGE', 'DISKON', 'HEMAT', 'POIN', 'QTY'];

    for (final line in lines.reversed) {
      final upper = line.toUpperCase();
      if (excludeKeywords.any(upper.contains)) continue;
      if (primaryTotalKeywords.any(upper.contains)) {
        final values = _extractNumericAmounts(line)
            .where((v) => v >= 500 && v <= 100000000)
            .toList();
        if (values.isNotEmpty) {
          values.sort();
          return values.last;
        }
      }
    }

    for (final line in lines.reversed) {
      final upper = line.toUpperCase();
      if (excludeKeywords.any(upper.contains)) continue;
      if (secondaryKeywords.any(upper.contains)) {
        final values = _extractNumericAmounts(line)
            .where((v) => v >= 500 && v <= 100000000)
            .toList();
        if (values.isNotEmpty) {
          values.sort();
          return values.last;
        }
      }
    }

    final allValues = <int>[];
    for (final line in lines) {
      final upper = line.toUpperCase();
      if (excludeKeywords.any(upper.contains)) continue;
      allValues.addAll(
        _extractNumericAmounts(line).where((v) => v >= 1000 && v <= 100000000),
      );
    }
    if (allValues.isEmpty) return null;
    allValues.sort();
    return allValues.last;
  }

  List<int> _extractNumericAmounts(String text) {
    final regex = RegExp(
      r'(?:Rp\.?\s*|IDR\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,9})(?:[.,]\d{2})?',
      caseSensitive: false,
    );
    final results = <int>[];
    for (final match in regex.allMatches(text)) {
      final raw = match.group(1);
      if (raw != null) {
        final digits = raw.replaceAll('.', '').replaceAll(',', '');
        final parsed = int.tryParse(digits);
        if (parsed != null) results.add(parsed);
      }
    }
    return results;
  }

  int? _extractDateMillis(String rawText) {
    final dmy = RegExp(r'\b(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2}|\d{2})\b')
        .firstMatch(rawText);
    if (dmy != null) {
      final day = int.tryParse(dmy.group(1)!);
      final month = int.tryParse(dmy.group(2)!);
      var year = int.tryParse(dmy.group(3)!);
      if (day != null && month != null && year != null) {
        if (year < 100) year += 2000;
        if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
          return DateTime(year, month, day).millisecondsSinceEpoch;
        }
      }
    }
    return null;
  }

  String _suggestCategory(String rawText) {
    final upper = rawText.toUpperCase();
    if (['APOTEK', 'KLINIK', 'FARMASI', 'OBAT', 'DOKTER', 'RUMAH SAKIT']
        .any(upper.contains)) {
      return 'Kesehatan';
    }
    if ([
      'GOJEK',
      'GRAB',
      'SPBU',
      'PERTAMINA',
      'SHELL',
      'BENSIN',
      'PARKIR',
      'TOL',
      'KAI',
      'TRANS',
    ].any(upper.contains)) {
      return 'Transportasi';
    }
    if (['PLN', 'LISTRIK', 'PDAM', 'WIFI', 'INTERNET', 'PULSA', 'PAKET DATA', 'KOS']
        .any(upper.contains)) {
      return 'Tagihan & Kos';
    }
    if ([
      'INDOMARET',
      'ALFAMART',
      'ALFAMIDI',
      'SUPERINDO',
      'HYPERMART',
      'MINIMARKET',
      'MART',
      'TOKO',
    ].any(upper.contains)) {
      return 'Belanja';
    }
    if (['BIOSKOP', 'XXI', 'CGV', 'GAME', 'TIKET', 'HIBURAN'].any(upper.contains)) {
      return 'Hiburan';
    }
    if ([
      'KOPI',
      'CAFE',
      'RESTO',
      'WARUNG',
      'MAKAN',
      'BAKMI',
      'NASI',
      'AYAM',
      'MINUM',
      'MIE',
      'ROTI',
    ].any(upper.contains)) {
      return 'Makan & Minum';
    }
    return 'Lainnya';
  }
}
