import 'dart:io';

import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/transaction_model.dart';

class DatabaseService extends GetxService {
  static const String localGuestUserId = 'local_guest';
  static const String _dbName = 'aruskas_local.db';
  static const String _tableName = 'transactions';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id TEXT NOT NULL,
            type TEXT NOT NULL,
            title TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category TEXT NOT NULL,
            transaction_date INTEGER NOT NULL,
            notes TEXT NOT NULL DEFAULT '',
            receipt_image_path TEXT,
            ocr_raw_text TEXT,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_transactions_user_date ON $_tableName(user_id, transaction_date DESC)',
        );
      },
    );
  }

  Future<List<TransactionModel>> getTransactionsByUser(String userId) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> saveTransaction(TransactionModel item) async {
    final db = await database;
    if (item.id == null) {
      return db.insert(_tableName, item.toMap());
    } else {
      await db.update(
        _tableName,
        item.toMap(),
        where: 'id = ? AND user_id = ?',
        whereArgs: [item.id, item.userId],
      );
      return item.id!;
    }
  }

  Future<void> deleteTransaction(TransactionModel item) async {
    final db = await database;
    await db.delete(
      _tableName,
      where: 'id = ? AND user_id = ?',
      whereArgs: [item.id, item.userId],
    );
    final path = item.receiptImagePath;
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }

  Future<int> migrateGuestTransactionsToUser(String targetUserId) async {
    if (targetUserId.isEmpty || targetUserId == localGuestUserId) return 0;
    final db = await database;
    return db.update(
      _tableName,
      {'user_id': targetUserId},
      where: 'user_id = ?',
      whereArgs: [localGuestUserId],
    );
  }
}
