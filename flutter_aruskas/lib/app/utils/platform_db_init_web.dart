import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

Future<void> initPlatformDatabaseFactory() async {
  databaseFactory = databaseFactoryFfiWeb;
}

Future<String> resolveDatabasePath(String dbName) async => dbName;
