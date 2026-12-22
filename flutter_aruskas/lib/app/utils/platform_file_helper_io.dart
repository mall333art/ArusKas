import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

bool localFileExists(String? path) {
  if (path == null || path.isEmpty) return false;
  return File(path).existsSync();
}

Future<void> deleteLocalFile(String? path) async {
  if (path == null || path.isEmpty) return;
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

Future<String> copyReceiptToAppDir(String sourcePath) async {
  final source = File(sourcePath);
  final appDir = await getApplicationDocumentsDirectory();
  final receiptsDir = Directory(p.join(appDir.path, 'receipts'));
  if (!await receiptsDir.exists()) {
    await receiptsDir.create(recursive: true);
  }
  final fileName = 'nota_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final destPath = p.join(receiptsDir.path, fileName);
  final copied = await source.copy(destPath);
  return copied.path;
}

Widget buildReceiptImageWidget(
  String path, {
  double? height,
  double? width,
  BoxFit fit = BoxFit.cover,
}) {
  return Image.file(
    File(path),
    height: height,
    width: width,
    fit: fit,
  );
}

Future<void> shareCsvPayload({
  required BuildContext context,
  required String fileName,
  required String monthLabel,
  required String csvContent,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;

  final dir = await getTemporaryDirectory();
  final filePath = p.join(dir.path, fileName);
  final file = File(filePath);
  await file.writeAsString(csvContent, encoding: utf8);

  await SharePlus.instance.share(
    ShareParams(
      text: 'Laporan Keuangan ArusKas - $monthLabel',
      subject: 'Laporan $monthLabel',
      files: [XFile(file.path, mimeType: 'text/csv')],
      sharePositionOrigin: origin,
    ),
  );
}
