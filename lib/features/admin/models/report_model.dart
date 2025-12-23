import 'package:cloud_firestore/cloud_firestore.dart';

class ReportModel {
  final String id;
  final String reporterId;
  final String reportedUserId;
  final String productId;
  final String reason;
  final String description; // Optional detail
  final DateTime timestamp;
  final String status; // 'pending', 'resolved', 'dismissed'

  ReportModel({
    required this.id,
    required this.reporterId,
    required this.reportedUserId,
    required this.productId,
    required this.reason,
    this.description = '',
    required this.timestamp,
    this.status = 'pending',
  });

  factory ReportModel.fromMap(Map<String, dynamic> map, String id) {
    return ReportModel(
      id: id,
      reporterId: map['reporterId'] ?? '',
      reportedUserId: map['reportedUserId'] ?? '',
      productId: map['productId'] ?? '',
      reason: map['reason'] ?? '',
      description: map['description'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: map['status'] ?? 'pending',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'productId': productId,
      'reason': reason,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status,
    };
  }
}
