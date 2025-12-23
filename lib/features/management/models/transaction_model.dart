import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionStatus {
  pending,
  payment_verified,
  completed,
  cancelled,
}

class TransactionModel {
  final String id;
  final String userId;
  final double amount;
  final String method; // bKash, Nagad
  final String trxId;
  final String description; // e.g. "10 Boost Credits"
  final TransactionStatus status;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata; // Store specific details like creditAmount or planId

  TransactionModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.method,
    required this.trxId,
    required this.description,
    this.status = TransactionStatus.pending,
    required this.createdAt,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'amount': amount,
      'method': method,
      'trxId': trxId,
      'description': description,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'metadata': metadata,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map, String id) {
    return TransactionModel(
      id: id,
      userId: map['userId'] ?? '',
      amount: (map['amount'] ?? 0).toDouble(),
      method: map['method'] ?? '',
      trxId: map['trxId'] ?? '',
      description: map['description'] ?? '',
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == (map['status'] ?? 'pending'),
        orElse: () => TransactionStatus.pending,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: map['metadata'],
    );
  }

  bool get isPremium {
    if (metadata?['type'] == 'subscription' || metadata?['type'] == 'premium') return true;
    // Smart fallback for legacy/misclassified data
    final desc = description.toLowerCase();
    return desc.contains('premium') || desc.contains('pro') || desc.contains('business') || desc.contains('upgrade');
  }

  bool get isBoost {
    // If it's definitely premium (by above logic), it's not a boost.
    if (isPremium) return false;
    return metadata?['type'] == 'boost' || metadata?['type'] == 'credits';
  }
}
