import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/app_error_handler.dart';
import '../../auth/providers/user_provider.dart';
import '../../feed/models/comment_model.dart';
import '../../feed/models/product_post.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(FirebaseFirestore.instance);
});

class FeedLimitNotifier extends Notifier<int> {
  static const int pageSize = 25;

  @override
  int build() => pageSize;

  void loadMore() {
    state = state + pageSize;
  }

  void reset() {
    state = pageSize;
  }
}

final feedLimitProvider = NotifierProvider<FeedLimitNotifier, int>(FeedLimitNotifier.new);

final productsStreamProvider = StreamProvider<List<ProductPost>>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  final limit = ref.watch(feedLimitProvider);
  final userAsync = ref.watch(userProvider);

  return repository.getProducts(limit: limit).map((products) {
    return userAsync.when(
      data: (user) {
        if (user == null) return products;
        return products.where((p) => !user.hiddenPosts.contains(p.id)).toList();
      },
      loading: () => products,
      error: (_, __) => products,
    );
  });
});

final productByIdProvider = StreamProvider.family<ProductPost?, String>((ref, id) {
  return FirebaseFirestore.instance
      .collection('products')
      .doc(id)
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists) return null;
        return ProductPost.fromMap(snapshot.data()!);
      });
});

class ProductRepository {
  final FirebaseFirestore _firestore;
  static const int boostCostCredits = 2;

  ProductRepository(this._firestore);

  Future<void> createProduct(ProductPost product) async {
    if (product.price <= 0) {
      throw const AppException(
        code: 'invalid-price',
        enMessage: 'Price must be greater than zero.',
        bnMessage: 'পণ্যের দাম শূন্যের চেয়ে বেশি হতে হবে।',
      );
    }

    final userRef = _firestore.collection('users').doc(product.userId);
    final productRef = _firestore.collection('products').doc(product.id);

    await _firestore.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      if (!userSnap.exists) {
        throw const AppException(
          code: 'user-not-found',
          enMessage: 'User account not found.',
          bnMessage: 'ব্যবহারকারীর অ্যাকাউন্ট পাওয়া যায়নি।',
        );
      }

      final userData = userSnap.data()!;
      if (userData['isBanned'] == true) {
        throw const AppException(
          code: 'account-banned',
          enMessage: 'Your account is suspended and cannot create listings.',
          bnMessage: 'আপনার অ্যাকাউন্ট স্থগিত থাকায় নতুন পোস্ট করা যাবে না।',
        );
      }

      final currentCredits = (userData['boostCredits'] as num?)?.toInt() ?? 0;
      if (product.isBoosted && currentCredits < boostCostCredits) {
        throw const AppException(
          code: 'insufficient-credits',
          enMessage: 'Not enough Boost Credits (2 credits required).',
          bnMessage: 'পর্যাপ্ত বুস্ট ক্রেডিট নেই (কমপক্ষে ২টি ক্রেডিট প্রয়োজন)।',
        );
      }

      final isVerified = userData['isVerified'] == true;
      final productMap = product.toMap();
      productMap['isVerified'] = isVerified;

      tx.set(productRef, productMap);

      final updates = <String, dynamic>{
        'stats.posts': FieldValue.increment(1),
      };
      if (product.isBoosted) {
        updates['boostCredits'] = FieldValue.increment(-boostCostCredits);
      }
      tx.update(userRef, updates);
    });
  }

  Stream<List<ProductPost>> getProducts({int limit = 25}) {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ProductPost.fromMap(doc.data())).toList();
    });
  }

  Future<List<ProductPost>> searchProducts({
    List<String>? categories,
    String query = '',
    int limit = 50,
  }) async {
    Query<Map<String, dynamic>> firestoreQuery = _firestore.collection('products');

    if (categories != null && categories.isNotEmpty) {
      if (categories.length == 1) {
        firestoreQuery = firestoreQuery.where('category', isEqualTo: categories.first);
      } else {
        firestoreQuery = firestoreQuery.where('category', whereIn: categories.take(10).toList());
      }
    } else {
      firestoreQuery = firestoreQuery.orderBy('createdAt', descending: true);
    }

    final snapshot = await firestoreQuery.limit(limit).get();
    final products = snapshot.docs.map((doc) => ProductPost.fromMap(doc.data())).toList();

    products.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return products;

    return products.where((p) {
      return p.title.toLowerCase().contains(normalizedQuery) ||
          p.description.toLowerCase().contains(normalizedQuery) ||
          p.location.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  Future<void> toggleLike(String productId, String userId) async {
    final docRef = _firestore.collection('products').doc(productId);
    await _firestore.runTransaction((tx) async {
      final doc = await tx.get(docRef);
      if (!doc.exists) return;

      final data = doc.data()!;
      final likedBy = List<String>.from(data['likedBy'] ?? []);
      final currentLikes = (data['likes'] as num?)?.toInt() ?? likedBy.length;

      if (likedBy.contains(userId)) {
        likedBy.remove(userId);
        tx.update(docRef, {
          'likes': (currentLikes - 1).clamp(0, 100000000),
          'likedBy': likedBy,
        });
      } else {
        likedBy.add(userId);
        tx.update(docRef, {
          'likes': currentLikes + 1,
          'likedBy': likedBy,
        });
      }
    });
  }

  Future<void> addComment(String productId, CommentModel comment) async {
    final productRef = _firestore.collection('products').doc(productId);
    final commentRef = productRef.collection('comments').doc();

    final batch = _firestore.batch();
    batch.set(commentRef, comment.toMap());
    batch.update(productRef, {
      'comments': FieldValue.increment(1),
    });
    await batch.commit();
  }

  Future<void> toggleCommentLike(String productId, String commentId, String userId) async {
    final commentRef = _firestore
        .collection('products')
        .doc(productId)
        .collection('comments')
        .doc(commentId);

    await _firestore.runTransaction((tx) async {
      final doc = await tx.get(commentRef);
      if (!doc.exists) return;

      final data = doc.data()!;
      final likedBy = List<String>.from(data['likedBy'] ?? []);
      final currentLikes = (data['likes'] as num?)?.toInt() ?? likedBy.length;

      if (likedBy.contains(userId)) {
        likedBy.remove(userId);
        tx.update(commentRef, {
          'likes': (currentLikes - 1).clamp(0, 100000000),
          'likedBy': likedBy,
        });
      } else {
        likedBy.add(userId);
        tx.update(commentRef, {
          'likes': currentLikes + 1,
          'likedBy': likedBy,
        });
      }
    });
  }

  Stream<List<CommentModel>> getComments(String productId, {int limit = 50}) {
    return _firestore
        .collection('products')
        .doc(productId)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommentModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> deleteProduct(String productId, String userId) async {
    await _firestore.collection('products').doc(productId).delete();

    await _firestore.collection('users').doc(userId).update({
      'stats.posts': FieldValue.increment(-1),
    });
  }

  Future<void> updateProduct(ProductPost product) async {
    if (product.price <= 0) {
      throw const AppException(
        code: 'invalid-price',
        enMessage: 'Price must be greater than zero.',
        bnMessage: 'পণ্যের দাম শূন্যের চেয়ে বেশি হতে হবে।',
      );
    }
    await _firestore.collection('products').doc(product.id).update(product.toMap());
  }

  Future<void> hidePost(String productId, String userId) async {
    await _firestore.collection('users').doc(userId).update({
      'hiddenPosts': FieldValue.arrayUnion([productId]),
    });
  }

  Future<void> markAsSold(String productId, String sellerId) async {
    await _firestore.runTransaction((transaction) async {
      final productRef = _firestore.collection('products').doc(productId);
      final sellerRef = _firestore.collection('users').doc(sellerId);

      transaction.update(productRef, {'isSold': true});
      transaction.update(sellerRef, {
        'stats.sold': FieldValue.increment(1),
      });
    });
  }
}
