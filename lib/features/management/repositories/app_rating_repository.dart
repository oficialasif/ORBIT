import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appRatingRepositoryProvider = Provider((ref) => AppRatingRepository(FirebaseFirestore.instance));

final appRatingStreamProvider = StreamProvider<double>((ref) {
  return ref.watch(appRatingRepositoryProvider).getAverageRating();
});

final appRatingCountStreamProvider = StreamProvider<int>((ref) {
  return ref.watch(appRatingRepositoryProvider).getRatingCount();
});

class AppRatingRepository {
  final FirebaseFirestore _firestore;

  AppRatingRepository(this._firestore);

  Stream<double> getAverageRating() {
    return _firestore.collection('stats').doc('app_data').snapshots().map((doc) {
      if (!doc.exists) return 0.0;
      final data = doc.data()!;
      final total = (data['totalRatings'] ?? 0) as int;
      final sum = (data['sumRatings'] ?? 0).toDouble();
      if (total == 0) return 0.0;
      return double.parse((sum / total).toStringAsFixed(1));
    });
  }

  Stream<int> getRatingCount() {
    return _firestore.collection('stats').doc('app_data').snapshots().map((doc) {
      if (!doc.exists) return 0;
      return (doc.data()!['totalRatings'] ?? 0) as int;
    });
  }

  Future<bool> submitRating(String uid, int rating) async {
    final docRef = _firestore.collection('stats').doc('app_data');
    final userRef = _firestore.collection('users').doc(uid);
    
    try {
      return await _firestore.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);
        if (!userSnapshot.exists) return false;
        
        // Check if already rated
        if (userSnapshot.data()?['hasRatedApp'] == true) {
          return false; // Already rated
        }
  
        final snapshot = await transaction.get(docRef);
        
        if (!snapshot.exists) {
          transaction.set(docRef, {
            'totalRatings': 1,
            'sumRatings': rating,
          });
        } else {
          final data = snapshot.data()!;
          final currentTotal = (data['totalRatings'] ?? 0) as int;
          final currentSum = (data['sumRatings'] ?? 0).toDouble();
          
          transaction.update(docRef, {
            'totalRatings': currentTotal + 1,
            'sumRatings': currentSum + rating,
          });
        }
        
        // Mark user as rated
        transaction.update(userRef, {'hasRatedApp': true});
        return true;
      });
    } catch (e) {
      print("Transaction failed: $e");
      return false;
    }
  }
}
