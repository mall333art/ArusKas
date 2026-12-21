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
  });

  final int? id;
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

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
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
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      userId: map['user_id'] as String? ?? 'local_guest',
      type: TransactionType.fromString(map['type'] as String? ?? 'expense'),
      title: map['title'] as String? ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      category: map['category'] as String? ?? 'Lainnya',
      transactionDate: (map['transaction_date'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      notes: map['notes'] as String? ?? '',
      receiptImagePath: map['receipt_image_path'] as String?,
      ocrRawText: map['ocr_raw_text'] as String?,
      createdAt: (map['created_at'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  TransactionModel copyWith({
    int? id,
    String? userId,
    TransactionType? type,
    String? title,
    int? amount,
    String? category,
    int? transactionDate,
    String? notes,
    String? receiptImagePath,
    String? ocrRawText,
    int? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      transactionDate: transactionDate ?? this.transactionDate,
      notes: notes ?? this.notes,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      ocrRawText: ocrRawText ?? this.ocrRawText,
      createdAt: createdAt ?? this.createdAt,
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
