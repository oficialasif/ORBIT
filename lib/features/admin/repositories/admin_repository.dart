import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:orbit/core/models/user_model.dart';
import 'package:orbit/features/management/models/transaction_model.dart';
import '../models/admin_stats_model.dart' as import_stats;

class AdminRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<TransactionModel>> getPendingTransactions({int limit = 100}) async {
    final snapshot = await _firestore
        .collection('transactions')
        .where('status', isEqualTo: 'pending')
        .limit(limit)
        .get();

    final transactions = snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();
    
    // Client-side sort to avoid composite index requirement
    transactions.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return transactions;
  }

  Future<void> verifyPayment(String transactionId) async {
    await _firestore.collection('transactions').doc(transactionId).update({
      'status': 'payment_verified',
    });
  }

  Future<void> rejectTransaction(String transactionId) async {
    await _firestore.collection('transactions').doc(transactionId).update({
      'status': 'cancelled',
    });
  }

  Future<List<TransactionModel>> getVerifiedBoostTransactions({int limit = 100}) async {
    final snapshot = await _firestore
        .collection('transactions')
        .where('status', isEqualTo: 'payment_verified')
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .where((t) => t.isBoost)
        .toList();
  }

  Future<List<TransactionModel>> getVerifiedPremiumTransactions({int limit = 100}) async {
    final snapshot = await _firestore
        .collection('transactions')
        .where('status', isEqualTo: 'payment_verified')
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .where((t) => t.isPremium)
        .toList();
  }

  Future<void> fulfillBoostTransaction(String transactionId, String userId, int amount) async {
    final batch = _firestore.batch();
    
    final userRef = _firestore.collection('users').doc(userId);
    final trxRef = _firestore.collection('transactions').doc(transactionId);

    batch.update(userRef, {
      'boostCredits': FieldValue.increment(amount),
    });
    
    batch.update(trxRef, {
      'status': 'completed',
    });

    await batch.commit();
  }

  Future<void> fulfillPremiumTransaction(String transactionId, String userId, String planName) async {
    final batch = _firestore.batch();
    
    final userRef = _firestore.collection('users').doc(userId);
    final trxRef = _firestore.collection('transactions').doc(transactionId);

    // Calculate expiry (30 days from now)
    final expiryDate = DateTime.now().add(const Duration(days: 30));

    batch.update(userRef, {
      'isVerified': true,
      'subscriptionPlan': planName,
      'subscriptionExpiry': Timestamp.fromDate(expiryDate),
    });

    batch.update(trxRef, {
      'status': 'completed',
    });

    await batch.commit();
  }

  Future<import_stats.AdminStats> getDashboardStats() async {
    try {
      // 1. Total Users
      final userSnapshot = await _firestore.collection('users').count().get();
      final totalUsers = userSnapshot.count ?? 0;

      // 2. Pending Transactions (Initial Payment Stage)
      final pendingSnapshot = await _firestore
          .collection('transactions')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();
      final pendingTransactions = pendingSnapshot.count ?? 0;

      // 3. Verified Transactions (Ready for processing - Boost vs Premium)
      final verifiedSnapshot = await _firestore
          .collection('transactions')
          .where('status', isEqualTo: 'payment_verified')
          .limit(200)
          .get();
      
      int pendingBoosts = 0;
      int pendingUpgrades = 0;

      for (var doc in verifiedSnapshot.docs) {
        final data = doc.data();
        final type = data['metadata']?['type'];
        if (type == 'boost') {
          pendingBoosts++;
        } else if (type == 'subscription' || type == 'premium') {
          pendingUpgrades++;
        }
      }

      // 4. Total Revenue & Graph Data (Last 6 Months)
      final sixMonthsAgo = DateTime.now().subtract(const Duration(days: 180));
      
      // Removed .where('createdAt') to avoid Composite Index requirement
      // Fetching all completed is safer for now (unless database is huge)
      final completedSnapshot = await _firestore
          .collection('transactions')
          .where('status', isEqualTo: 'completed')
          .limit(500)
          .get();
      
      double totalRevenue = 0;
      List<double> monthlyRevenue = List.filled(6, 0.0);
      final now = DateTime.now();

      for (var doc in completedSnapshot.docs) {
        final data = doc.data();
        final amount = (data['amount'] ?? 0) as num;
        
        // Calculate total revenue from ALL time
        totalRevenue += amount;

        // Bucketing for Graph (Last 6 months only)
        if (data['createdAt'] != null) {
          final date = (data['createdAt'] as Timestamp).toDate();
          if (date.isAfter(sixMonthsAgo)) {
             final diffMonth = (now.year - date.year) * 12 + now.month - date.month;
            
             if (diffMonth >= 0 && diffMonth < 6) {
                int index = 5 - diffMonth; // 5 = current month, 0 = 6 months ago
                if (index >= 0 && index < 6) {
                   monthlyRevenue[index] += amount.toDouble();
                }
             }
          }
        }
      }

      // 5. Weekly Activity (Last 4 Weeks)
      final fourWeeksAgo = DateTime.now().subtract(const Duration(days: 28));
      
      // New Users (bounded for scalability)
      final recentUsersSnapshot = await _firestore
          .collection('users')
          .where('joinedAt', isGreaterThan: Timestamp.fromDate(fourWeeksAgo))
          .limit(500)
          .get();
      
      List<int> weeklyNewUsers = List.filled(4, 0);
      for(var doc in recentUsersSnapshot.docs) {
          final joinDate = (doc.data()['joinedAt'] as Timestamp).toDate();
          final daysDiff = now.difference(joinDate).inDays;
          int weekIndex = 3 - (daysDiff ~/ 7); // 3 = this week, 0 = 4 weeks ago
          if (weekIndex >= 0 && weekIndex < 4) {
              weeklyNewUsers[weekIndex]++;
          }
      }

      // New Posts (bounded for scalability)
      final recentPostsSnapshot = await _firestore
          .collection('products')
          .where('createdAt', isGreaterThan: Timestamp.fromDate(fourWeeksAgo))
          .limit(500)
          .get();
      
      List<int> weeklyNewPosts = List.filled(4, 0);
      for(var doc in recentPostsSnapshot.docs) {
          final createDate = (doc.data()['createdAt'] as Timestamp).toDate();
          final daysDiff = now.difference(createDate).inDays;
          int weekIndex = 3 - (daysDiff ~/ 7); 
          if (weekIndex >= 0 && weekIndex < 4) {
              weeklyNewPosts[weekIndex]++;
          }
      }

      return import_stats.AdminStats(
        totalUsers: totalUsers,
        pendingTransactions: pendingTransactions,
        pendingBoosts: pendingBoosts,
        pendingUpgrades: pendingUpgrades,
        totalRevenue: totalRevenue,
        monthlyRevenue: monthlyRevenue,
        weeklyNewUsers: weeklyNewUsers,
        weeklyNewPosts: weeklyNewPosts,
      );

    } catch (e) {
      print('Error calculating stats: $e');
      return import_stats.AdminStats();
    }
  }

  // --- User Management ---

  Future<List<UserModel>> getAllUsers() async {
    final snapshot = await _firestore.collection('users').orderBy('joinedAt', descending: true).limit(50).get();
    return snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList();
  }

  Future<void> updateUserVerification(String userId, bool isVerified) async {
    await _firestore.collection('users').doc(userId).update({
      'isVerified': isVerified,
    });
  }

  Future<void> deleteUser(String userId) async {
    // Note: This only deletes the Firestore document. 
    await _firestore.collection('users').doc(userId).delete();
  }

  // --- Post Management ---

  Future<void> deletePost(String postId) async {
      await _firestore.collection('products').doc(postId).delete();
  }

  // --- Transaction History ---

  Future<List<TransactionModel>> getAllTransactions() async {
    final snapshot = await _firestore
        .collection('transactions')
        .orderBy('createdAt', descending: true)
        .limit(100) // Limit to last 100 for now
        .get();

    return snapshot.docs
        .map((doc) => TransactionModel.fromMap(doc.data(), doc.id))
        .toList();
  }
}
