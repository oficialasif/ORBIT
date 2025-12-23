import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/review_model.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(FirebaseFirestore.instance);
});

class ReviewRepository {
  final FirebaseFirestore _firestore;

  ReviewRepository(this._firestore);

  Stream<List<ReviewModel>> getReviews(String sellerId) {
    return _firestore
        .collection('users')
        .doc(sellerId)
        .collection('reviews')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ReviewModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  Future<void> addReview(String sellerId, ReviewModel review) async {
    final sellerRef = _firestore.collection('users').doc(sellerId);
    final reviewRef = sellerRef.collection('reviews').doc(); // Auto-ID

    await _firestore.runTransaction((transaction) async {
      final sellerDoc = await transaction.get(sellerRef);
      if (!sellerDoc.exists) return;

      final data = sellerDoc.data()!;
      final stats = data['stats'] as Map<String, dynamic>? ?? {};
      
      double currentRating = (stats['rating'] ?? 0.0).toDouble();
      int currentCount = stats['reviewCount'] ?? 0;

      // Calculate new average
      double newRating = ((currentRating * currentCount) + review.rating) / (currentCount + 1);
      
      // Update User Stats
      transaction.update(sellerRef, {
        'stats.rating': newRating,
        'stats.reviewCount': currentCount + 1,
      });

      // Add Review
      transaction.set(reviewRef, review.toMap());
    });
  }
}
