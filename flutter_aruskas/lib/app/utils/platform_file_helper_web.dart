import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

bool localFileExists(String? path) => (path ?? '').isNotEmpty;

Future<void> deleteLocalFile(String? path) async {}

Future<String> copyReceiptToAppDir(String sourcePath) async => sourcePath;

Widget buildReceiptImageWidget(
  String path, {
  double? height,
  double? width,
  BoxFit fit = BoxFit.cover,
}) {
  return Image.network(
    path,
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
  final bytes = Uint8List.fromList(utf8.encode(csvContent));

  await SharePlus.instance.share(
    ShareParams(
      text: 'Laporan Keuangan ArusKas - $monthLabel',
      subject: 'Laporan $monthLabel',
      files: [XFile.fromData(bytes, mimeType: 'text/csv', name: fileName)],
      sharePositionOrigin: origin,
    ),
  );
}
