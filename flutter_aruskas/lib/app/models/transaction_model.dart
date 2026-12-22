import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

enum TransactionType {
  expense('Pengeluaran'),
  income('Pemasukan');

  const TransactionType(this.label);
  final String label;

  static TransactionType fromString(String raw) {
    return TransactionType.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => TransactionType.expense,
    );
  }
}

enum SyncStatus {
  synced('Tersinkron'),
  pendingUpsert('Menunggu Sinkron'),
  pendingDelete('Menunggu Hapus');

  const SyncStatus(this.label);
  final String label;

  static SyncStatus fromString(String raw) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => SyncStatus.pendingUpsert,
    );
  }
}

class ArusKasCategories {
  static const List<String> expenseCategories = [
    'Makan & Minum',
    'Transportasi',
    'Belanja',
    'Tagihan & Kos',
    'Hiburan',
    'Kesehatan',
    'Lainnya',
  ];

  static const List<String> incomeCategories = [
    'Gaji',
    'Uang Saku',
    'Freelance',
    'Bonus',
    'Lainnya',
  ];

  static List<String> forType(TransactionType type) =>
      type == TransactionType.expense ? expenseCategories : incomeCategories;

  static String defaultFor(TransactionType type) => forType(type).first;

  static IconData iconFor(String category) {
    switch (category) {
      case 'Makan & Minum':
        return Icons.restaurant_rounded;
      case 'Transportasi':
        return Icons.directions_car_rounded;
      case 'Belanja':
        return Icons.shopping_bag_rounded;
      case 'Tagihan & Kos':
        return Icons.home_rounded;
      case 'Hiburan':
        return Icons.movie_rounded;
      case 'Kesehatan':
        return Icons.local_hospital_rounded;
      case 'Gaji':
        return Icons.account_balance_wallet_rounded;
      case 'Uang Saku':
        return Icons.school_rounded;
      case 'Freelance':
        return Icons.work_rounded;
      case 'Bonus':
        return Icons.card_giftcard_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}

class TransactionModel {
  const TransactionModel({
    this.id,
    this.remoteId,
    required this.userId,
    required this.type,
    required this.title,
    required this.amount,
    required this.category,
    required this.transactionDate,
    this.notes = '',
    this.receiptImagePath,
    this.ocrRawText,
    required this.createdAt,
    int? updatedAt,
    this.syncStatus = SyncStatus.pendingUpsert,
  }) : updatedAt = updatedAt ?? createdAt;

  final int? id;
  final String? remoteId;
  final String userId;
  final TransactionType type;
  final String title;
  final int amount;
  final String category;
  final int transactionDate;
  final String notes;
  final String? receiptImagePath;
  final String? ocrRawText;
  final int createdAt;
  final int updatedAt;
  final SyncStatus syncStatus;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'remote_id': remoteId,
        'user_id': userId,
        'type': type.name,
        'title': title,
        'amount': amount,
        'category': category,
        'transaction_date': transactionDate,
        'notes': notes,
        'receipt_image_path': receiptImagePath,
        'ocr_raw_text': ocrRawText,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'sync_status': syncStatus.name,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final created = (map['created_at'] as num?)?.toInt() ?? now;
    return TransactionModel(
      id: map['id'] as int?,
      remoteId: map['remote_id'] as String?,
      userId: map['user_id'] as String? ?? 'local_guest',
      type: TransactionType.fromString(map['type'] as String? ?? 'expense'),
      title: map['title'] as String? ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      category: map['category'] as String? ?? 'Lainnya',
      transactionDate: (map['transaction_date'] as num?)?.toInt() ?? now,
      notes: map['notes'] as String? ?? '',
      receiptImagePath: map['receipt_image_path'] as String?,
      ocrRawText: map['ocr_raw_text'] as String?,
      createdAt: created,
      updatedAt: (map['updated_at'] as num?)?.toInt() ?? created,
      syncStatus: SyncStatus.fromString(
        map['sync_status'] as String? ?? SyncStatus.pendingUpsert.name,
      ),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'userId': userId,
        'type': type.name,
        'title': title,
        'amount': amount,
        'category': category,
        'transactionDate': transactionDate,
        'notes': notes,
        'ocrRawText': ocrRawText,
        'hasReceipt': (receiptImagePath ?? '').isNotEmpty,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory TransactionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
    String uid,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    final now = DateTime.now().millisecondsSinceEpoch;
    final created = (data['createdAt'] as num?)?.toInt() ?? now;
    return TransactionModel(
      remoteId: doc.id,
      userId: data['userId'] as String? ?? uid,
      type: TransactionType.fromString(data['type'] as String? ?? 'expense'),
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      category: data['category'] as String? ?? 'Lainnya',
      transactionDate: (data['transactionDate'] as num?)?.toInt() ?? now,
      notes: data['notes'] as String? ?? '',
      ocrRawText: data['ocrRawText'] as String?,
      createdAt: created,
      updatedAt: (data['updatedAt'] as num?)?.toInt() ?? created,
      syncStatus: SyncStatus.synced,
    );
  }

  TransactionModel copyWith({
    int? id,
    String? remoteId,
    bool clearRemoteId = false,
    String? userId,
    TransactionType? type,
    String? title,
    int? amount,
    String? category,
    int? transactionDate,
    String? notes,
    String? receiptImagePath,
    bool clearReceiptImagePath = false,
    String? ocrRawText,
    bool clearOcrRawText = false,
    int? createdAt,
    int? updatedAt,
    SyncStatus? syncStatus,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      remoteId: clearRemoteId ? null : (remoteId ?? this.remoteId),
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      transactionDate: transactionDate ?? this.transactionDate,
      notes: notes ?? this.notes,
      receiptImagePath: clearReceiptImagePath
          ? null
          : (receiptImagePath ?? this.receiptImagePath),
      ocrRawText: clearOcrRawText ? null : (ocrRawText ?? this.ocrRawText),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

class CategorySummary {
  const CategorySummary({
    required this.category,
    required this.totalAmount,
    required this.percentage,
  });

  final String category;
  final int totalAmount;
  final double percentage;
}

class DailyCashflowPoint {
  const DailyCashflowPoint({
    required this.day,
    required this.income,
    required this.expense,
  });

  final int day;
  final int income;
  final int expense;
}
