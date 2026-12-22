import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';

import '../models/transaction_model.dart';
import '../utils/platform_db_init.dart';
import '../utils/platform_file_helper.dart';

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
    await initPlatformDatabaseFactory();
    final dbPath = await resolveDatabasePath(_dbName);
    return openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            remote_id TEXT,
            user_id TEXT NOT NULL,
            type TEXT NOT NULL,
            title TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category TEXT NOT NULL,
            transaction_date INTEGER NOT NULL,
            notes TEXT NOT NULL DEFAULT '',
            receipt_image_path TEXT,
            ocr_raw_text TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            sync_status TEXT NOT NULL DEFAULT 'pendingUpsert'
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_transactions_user_date ON $_tableName(user_id, transaction_date DESC)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE $_tableName ADD COLUMN remote_id TEXT');
          await db.execute(
            'ALTER TABLE $_tableName ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE $_tableName ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'pendingUpsert'",
          );
          await db.execute('UPDATE $_tableName SET updated_at = created_at');
        }
      },
    );
  }

  Future<List<TransactionModel>> getTransactionsByUser(String userId) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ? AND sync_status != ?',
      whereArgs: [userId, SyncStatus.pendingDelete.name],
      orderBy: 'transaction_date DESC, created_at DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getPendingSyncTransactions(String userId) async {
    final db = await database;
    final rows = await db.query(
      _tableName,
      where: 'user_id = ? AND sync_status != ?',
      whereArgs: [userId, SyncStatus.synced.name],
      orderBy: 'updated_at ASC',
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

  Future<void> markOrDeleteTransaction(TransactionModel item) async {
    final db = await database;
    if ((item.remoteId ?? '').isNotEmpty && item.userId != localGuestUserId) {
      await db.update(
        _tableName,
        {
          'sync_status': SyncStatus.pendingDelete.name,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'id = ? AND user_id = ?',
        whereArgs: [item.id, item.userId],
      );
    } else {
      await db.delete(
        _tableName,
        where: 'id = ? AND user_id = ?',
        whereArgs: [item.id, item.userId],
      );
    }
    await deleteLocalFile(item.receiptImagePath);
  }

  Future<void> hardDeleteById(int id) async {
    final db = await database;
    await db.delete(_tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateSyncState({
    required int id,
    String? remoteId,
    required SyncStatus syncStatus,
  }) async {
    final db = await database;
    final payload = <String, dynamic>{
      'sync_status': syncStatus.name,
      if (remoteId != null) 'remote_id': remoteId,
    };
    await db.update(_tableName, payload, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> upsertFromFirestore(TransactionModel remoteItem) async {
    final remoteId = remoteItem.remoteId;
    if (remoteId == null || remoteId.isEmpty) return;

    final db = await database;
    final existing = await db.query(
      _tableName,
      where: 'remote_id = ? AND user_id = ?',
      whereArgs: [remoteId, remoteItem.userId],
      limit: 1,
    );

    if (existing.isEmpty) {
      await db.insert(_tableName, remoteItem.toMap());
      return;
    }

    final local = TransactionModel.fromMap(existing.first);
    if (local.syncStatus == SyncStatus.pendingDelete) {
      return;
    }
    if (local.syncStatus == SyncStatus.pendingUpsert &&
        local.updatedAt > remoteItem.updatedAt) {
      return;
    }

    final merged = remoteItem.copyWith(
      id: local.id,
      receiptImagePath: local.receiptImagePath,
      ocrRawText: remoteItem.ocrRawText ?? local.ocrRawText,
      syncStatus: SyncStatus.synced,
    );
    await db.update(
      _tableName,
      merged.toMap(),
      where: 'id = ?',
      whereArgs: [local.id],
    );
  }

  Future<int> migrateGuestTransactionsToUser(String targetUserId) async {
    if (targetUserId.isEmpty || targetUserId == localGuestUserId) return 0;
    final db = await database;
    return db.update(
      _tableName,
      {
        'user_id': targetUserId,
        'sync_status': SyncStatus.pendingUpsert.name,
      },
      where: 'user_id = ?',
      whereArgs: [localGuestUserId],
    );
  }
}
