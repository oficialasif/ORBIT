import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final sellerStatsRepositoryProvider = Provider((ref) => SellerStatsRepository(FirebaseFirestore.instance));

final topSellerStatusProvider = FutureProvider.family<bool, int>((ref, mySoldCount) {
  return ref.watch(sellerStatsRepositoryProvider).isTopSeller(mySoldCount);
});

class SellerStatsRepository {
  final FirebaseFirestore _firestore;

  SellerStatsRepository(this._firestore);

  Future<bool> isTopSeller(int mySoldCount) async {
    // If user hasn't sold anything, they can't be a top seller unless fewer than 100 users exist and all have 0.
    // But typically "Top Seller" implies some activity. Let's say at least 1 sale.
    if (mySoldCount == 0) return false;

    try {
      final countQuery = _firestore
          .collection('users')
          .where('stats.sold', isGreaterThan: mySoldCount)
          .count();
      
      final aggregateQuerySnapshot = await countQuery.get();
      final count = aggregateQuerySnapshot.count; // Number of people with MORE sales than me.
      
      // If fewer than 100 people have more sales, I am in the top 100.
      // e.g. if 0 people have more, I am #1. If 99 people have more, I am #100.
      return (count ?? 0) < 100;
    } catch (e) {
      // If index is missing or error, default false to be safe
      return false;
    }
  }
}
