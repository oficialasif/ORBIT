import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/app_error_handler.dart';
import '../models/transaction_model.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(FirebaseFirestore.instance);
});

class PaymentRepository {
  final FirebaseFirestore _firestore;
  static final RegExp _trxIdRegex = RegExp(r'^[A-Za-z0-9\-_]{6,32}$');

  PaymentRepository(this._firestore);

  static String? validateTrxId(String? rawTrxId) {
    final trx = (rawTrxId ?? '').trim();
    if (trx.isEmpty) {
      return 'Transaction ID is required.';
    }
    if (!_trxIdRegex.hasMatch(trx)) {
      return 'Transaction ID must be 6–32 alphanumeric characters.';
    }
    return null;
  }

  Future<void> submitTransactionRequest(TransactionModel transaction) async {
    final trimmedTrx = transaction.trxId.trim();
    if (validateTrxId(trimmedTrx) != null) {
      throw const AppException(
        code: 'invalid-trx-id',
        enMessage: 'Transaction ID must be 6–32 letters or numbers.',
        bnMessage: 'ট্রানজেকশন আইডি (TrxID) ৬ থেকে ৩২ অক্ষরের মধ্যে হতে হবে।',
      );
    }

    if (transaction.amount <= 0) {
      throw const AppException(
        code: 'invalid-amount',
        enMessage: 'Payment amount must be greater than zero.',
        bnMessage: 'পেমেন্টের পরিমাণ শূন্যের চেয়ে বেশি হতে হবে।',
      );
    }

    // Prevent duplicate TrxID submissions (ignoring cancelled ones)
    final existing = await _firestore
        .collection('transactions')
        .where('trxId', isEqualTo: trimmedTrx)
        .limit(5)
        .get();

    final hasDuplicate = existing.docs.any(
      (doc) => doc.data()['status'] != TransactionStatus.cancelled.name,
    );
    if (hasDuplicate) {
      throw const AppException(
        code: 'duplicate-trx-id',
        enMessage: 'This Transaction ID has already been submitted.',
        bnMessage: 'এই ট্রানজেকশন আইডি (TrxID) ইতিমধ্যেই জমা দেওয়া হয়েছে।',
      );
    }

    final cleanMap = transaction.toMap()..['trxId'] = trimmedTrx;
    await _firestore.collection('transactions').doc(transaction.id).set(cleanMap);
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
      trxId: trxId.trim(),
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
        .limit(50)
        .get();

    final transactions = snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();

    transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return transactions;
  }
}
