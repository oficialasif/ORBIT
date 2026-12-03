import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_message.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(FirebaseFirestore.instance);
});

class ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepository(this._firestore);

  // Send a message
  Future<void> sendMessage(
    String chatId,
    ChatMessage message, {
    String? otherUserId,
    String? productId,
  }) async {
    final chatRef = _firestore.collection('chats').doc(chatId);

    // Ensure chat document exists with participants before creating message,
    // because Firestore security rules check chat participants on message create.
    if (otherUserId != null && otherUserId.isNotEmpty) {
      final chatSnap = await chatRef.get();
      if (!chatSnap.exists) {
        await chatRef.set({
          'participants': [message.senderId, otherUserId],
          if (productId != null && productId.isNotEmpty) 'productId': productId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    }

    // Save message to subcollection 'messages' of the chat document
    await chatRef.collection('messages').add(message.toMap());

    // Update last message in chat document
    await chatRef.update({
      'lastMessage': message.text,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Get messages stream (bounded for scalability)
  Stream<List<ChatMessage>> getMessages(String chatId, {int limit = 60}) {
    return _firestore
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatMessage.fromMap(doc.data(), doc.id)).toList();
    });
  }

  // Create or Get Chat ID (simplified)
  Future<String> getChatId(String userId, String otherUserId, String productId) async {
    // Generate a consistent ID or query for existing chat
    // For this prototype, simple composite key:
    final List<String> ids = [userId, otherUserId];
    ids.sort();
    final chatId = '${ids[0]}_${ids[1]}_$productId'; 
    
    // Ensure chat doc exists
    final chatDoc = await _firestore.collection('chats').doc(chatId).get();
    if (!chatDoc.exists) {
      await _firestore.collection('chats').doc(chatId).set({
        'participants': [userId, otherUserId],
        'productId': productId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return chatId;
  }
  // Get all chats for a user
  Stream<List<Map<String, dynamic>>> getChats(String userId, {int limit = 50}) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs;
      docs.sort((a, b) {
        final t1 = a.data()['updatedAt'] as Timestamp?;
        final t2 = b.data()['updatedAt'] as Timestamp?;
        if (t1 == null) return 1;
        if (t2 == null) return -1;
        return t2.compareTo(t1); 
      });

      return docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }
}
