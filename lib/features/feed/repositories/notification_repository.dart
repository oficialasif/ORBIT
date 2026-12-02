import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/user_provider.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final FirebaseFirestore _firestore;
  final Set<String> _seededCheckedUsers = {};

  NotificationRepository(this._firestore);

  Stream<List<NotificationModel>> getNotifications(String userId, {int limit = 50}) {
    if (_seededCheckedUsers.add(userId)) {
      _checkAndSeed(userId);
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> markAsRead(String userId, String notificationId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> sendNotification(String receiverId, NotificationModel notification) async {
    await _firestore
        .collection('users')
        .doc(receiverId)
        .collection('notifications')
        .doc(notification.id)
        .set(notification.toMap());
  }

  // Demo Logic: If user has 0 notifications, add some fake ones
  Future<void> _checkAndSeed(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      final batch = _firestore.batch();
      final collection = _firestore.collection('users').doc(userId).collection('notifications');

      // 1. Admin Notification
      final doc1 = collection.doc();
      batch.set(doc1, {
        'type': 'admin',
        'title': 'Welcome to Orbit! 🚀',
        'body': 'We are excited to have you here. Start listing your items today!',
        'createdAt': Timestamp.now(),
        'isRead': false,
        'metadata': null,
      });

      // 2. Post Notification (Fake Follow)
      final doc2 = collection.doc();
      batch.set(doc2, {
        'type': 'post',
        'title': 'New Listing from TechStore',
        'body': 'TechStore just listed "iPhone 15 Pro Max". Check it out!',
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 2))),
        'isRead': false,
        'metadata': {'productId': 'demo_product_id'}, // In real app, this would be valid
      });

      // 3. Message Notification
      final doc3 = collection.doc();
      batch.set(doc3, {
        'type': 'message',
        'title': 'New Message',
        'body': 'A buyer is interested in your item.',
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 1))),
        'isRead': true,
        'metadata': {'chatId': 'demo_chat_id'},
      });

      await batch.commit();
    }
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(FirebaseFirestore.instance);
});

final notificationsStreamProvider = StreamProvider<List<NotificationModel>>((ref) {
  final user = ref.watch(userProvider);
  if (user.value == null) return const Stream.empty();
  
  final repository = ref.read(notificationRepositoryProvider);
  return repository.getNotifications(user.value!.uid);
});
