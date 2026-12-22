import 'package:flutter/material.dart';

bool localFileExists(String? path) => false;

Future<void> deleteLocalFile(String? path) async {}

Future<String> copyReceiptToAppDir(String sourcePath) async => sourcePath;

Widget buildReceiptImageWidget(
  String path, {
  double? height,
  double? width,
  BoxFit fit = BoxFit.cover,
}) {
  return const SizedBox.shrink();
}

Future<void> shareCsvPayload({
  required BuildContext context,
  required String fileName,
  required String monthLabel,
  required String csvContent,
}) async {}
