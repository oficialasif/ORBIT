import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../auth/providers/user_provider.dart';
import '../../feed/models/comment_model.dart';
import '../../feed/models/product_post.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(FirebaseFirestore.instance);
});

final productsStreamProvider = StreamProvider<List<ProductPost>>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  final userAsync = ref.watch(userProvider);
  
  return repository.getProducts().map((products) {
    return userAsync.when(
      data: (user) {
        if (user == null) return products;
        return products.where((p) => !user.hiddenPosts.contains(p.id)).toList();
      },
      loading: () => products, // Or empty? specific behavior during load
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

  ProductRepository(this._firestore);

  Future<void> createProduct(ProductPost product) async {
    // Fetch user to get current verification status
    final userDoc = await _firestore.collection('users').doc(product.userId).get();
    final isVerified = userDoc.data()?['isVerified'] ?? false;
    
    // Create product map with isVerified
    final productMap = product.toMap();
    productMap['isVerified'] = isVerified;

    await _firestore.collection('products').doc(product.id).set(productMap);
    
    // Also update user stats (increment posts count)
    // In a real app, use Cloud Functions. Here, client-side transaction or batch.
    final userRef = _firestore.collection('users').doc(product.userId);
    final updates = <String, dynamic>{
      'stats.posts': FieldValue.increment(1),
    };

    if (product.isBoosted) {
      updates['boostCredits'] = FieldValue.increment(-2);
    }

    await userRef.update(updates);
  }

  Stream<List<ProductPost>> getProducts() {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ProductPost.fromMap(doc.data())).toList();
    });
  }

  Future<void> toggleLike(String productId, String userId) async {
    final docRef = _firestore.collection('products').doc(productId);
    final doc = await docRef.get();
    
    if (!doc.exists) return; // Should handle error
    
    final data = doc.data()!;
    // Since our Model uses an int 'likes', we don't have the full list of users who liked it in this simple model.
    // Ideally, we should have a 'likedBy' array.
    // For this prototype, I'll check if we have a subcollection or just increment/decrement and assume local state management handles the immediate UI 
    // BUT the user wants it functional.
    // Let's assume we add a 'likedBy' array to the document if it doesn't exist, or just toggle a subcollection 'likes'.

    final likedBy = List<String>.from(data['likedBy'] ?? []);

    if (likedBy.contains(userId)) {
      await docRef.update({
        'likes': FieldValue.increment(-1),
        'likedBy': FieldValue.arrayRemove([userId]),
      });
    } else {
      await docRef.update({
        'likes': FieldValue.increment(1),
        'likedBy': FieldValue.arrayUnion([userId]),
      });
    }
  }

  Future<void> addComment(String productId, CommentModel comment) async {
    await _firestore
        .collection('products')
        .doc(productId)
        .collection('comments')
        .add(comment.toMap());
        
    // Update comment count on product
    await _firestore.collection('products').doc(productId).update({
      'comments': FieldValue.increment(1),
    });
  }

  Stream<List<CommentModel>> getComments(String productId) {
    return _firestore
        .collection('products')
        .doc(productId)
        .collection('comments')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommentModel.fromMap(doc.data(), doc.id))
            .toList());
  }
  Future<void> deleteProduct(String productId, String userId) async {
    await _firestore.collection('products').doc(productId).delete();
    
    // Decrement user post count
    await _firestore.collection('users').doc(userId).update({
      'stats.posts': FieldValue.increment(-1),
    });
  }

  Future<void> updateProduct(ProductPost product) async {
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
      
      // Update product status
      transaction.update(productRef, {'isSold': true});
      
      // Update seller stats
      transaction.update(sellerRef, {
        'stats.sold': FieldValue.increment(1),
        // Optionally decrement active posts? 'stats.posts': FieldValue.increment(-1)
        // Usually sold items are still visible but marked sold, so technically still a post.
        // But if "Active" means unsold, then decrement. 
        // Let's assume Active = Unsold.
        'stats.posts': FieldValue.increment(-1),
      });
    });
  }
}
