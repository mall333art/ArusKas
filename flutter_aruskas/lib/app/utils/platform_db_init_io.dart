import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> initPlatformDatabaseFactory() async {
  if (Platform.isLinux || Platform.isWindows) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}

Future<String> resolveDatabasePath(String dbName) async {
  final dir = await getDatabasesPath();
  return p.join(dir, dbName);
}
