import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';

import '../../firebase_options.dart';
import '../models/transaction_model.dart';

class FirestoreService extends GetxService {
  bool get isReady =>
      DefaultFirebaseOptions.isSupportedPlatform && Firebase.apps.isNotEmpty;

  FirebaseFirestore get _firestore => FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.firestoreDatabaseId,
      );

  CollectionReference<Map<String, dynamic>> _userTransactionsRef(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('transactions');
  }

  Future<String> createTransaction(String uid, TransactionModel item) async {
    final doc = await _userTransactionsRef(uid).add(item.toFirestore());
    return doc.id;
  }

  Future<void> updateTransaction(String uid, TransactionModel item) async {
    final remoteId = item.remoteId;
    if (remoteId == null || remoteId.isEmpty) {
      throw ArgumentError('remoteId wajib ada untuk memperbarui Firestore');
    }
    await _userTransactionsRef(uid)
        .doc(remoteId)
        .set(item.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteTransaction(String uid, String remoteId) async {
    await _userTransactionsRef(uid).doc(remoteId).delete();
  }

  Future<List<TransactionModel>> fetchTransactions(String uid) async {
    final snapshot = await _userTransactionsRef(uid)
        .orderBy('transactionDate', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => TransactionModel.fromFirestore(doc, uid))
        .toList();
  }
}
