import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/report_model.dart';

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return ReportRepository(FirebaseFirestore.instance);
});

class ReportRepository {
  final FirebaseFirestore _firestore;

  ReportRepository(this._firestore);

  Future<void> submitReport(ReportModel report) async {
    await _firestore.collection('reports').doc(report.id).set(report.toMap());
  }

  Stream<List<ReportModel>> getPendingReports() {
    return _firestore
        .collection('reports')
        .where('status', isEqualTo: 'pending')
        // .orderBy('timestamp', descending: true) // Removed to avoid index requirement
        .snapshots()
        .map((snapshot) {
          final reports = snapshot.docs
            .map((doc) => ReportModel.fromMap(doc.data(), doc.id))
            .toList();
          // Client-side sorting
          reports.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return reports;
        });
  }

  Future<void> dismissReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).update({'status': 'dismissed'});
  }

  Future<void> resolveReport(String reportId) async {
    await _firestore.collection('reports').doc(reportId).update({'status': 'resolved'});
  }

  // Admin Actions
  Future<void> deletePost(String productId, String userId) async {
    // Re-use logic similar to ProductRepository, but here we might want to flag why
    // Or just call the product deletion logic directly if we had a service.
    // For now, raw delete:
    await _firestore.collection('products').doc(productId).delete();
    
    // Decrement user post count (safely)
    final userRef = _firestore.collection('users').doc(userId);
    // Standard decrement, assuming field exists
    await userRef.update({
      'stats.posts': FieldValue.increment(-1),
    });
  }

  Future<void> warnUser(String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'warningCount': FieldValue.increment(1),
    });
  }

  Future<void> banUser(String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'isBanned': true,
    });
  }
}
