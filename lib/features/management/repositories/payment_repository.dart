import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction_model.dart';
import 'package:uuid/uuid.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(FirebaseFirestore.instance);
});

class PaymentRepository {
  final FirebaseFirestore _firestore;

  PaymentRepository(this._firestore);

  Future<void> submitTransactionRequest(TransactionModel transaction) async {
    await _firestore
        .collection('transactions')
        .doc(transaction.id)
        .set(transaction.toMap());
  }

  // Helper to create a transaction model easily
  TransactionModel createTransactionModel({
    required String userId,
    required double amount,
    required String method,
    required String trxId,
    required String description,
    required Map<String, dynamic> metadata,
  }) {
    return TransactionModel(
      id: const Uuid().v4(),
      userId: userId,
      amount: amount,
      method: method,
      trxId: trxId,
      description: description,
      status: TransactionStatus.pending,
      createdAt: DateTime.now(),
      metadata: metadata,
    );
  }

  Future<List<TransactionModel>> getUserTransactions(String userId) async {
    final snapshot = await _firestore
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        // .orderBy('createdAt', descending: true) // Removed to avoid index requirement
        .get();

    final transactions = snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();
    
    // Client-side sort
    transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return transactions;
  }
}
