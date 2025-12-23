import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, deal }

class ChatMessage {
  final String id;
  final String text;
  final String senderId;
  final bool isMe; // Helper, computed or passed
  final String time; // Display string, derived from timestamp or stored
  final MessageType type;
  final DateTime? timestamp;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.senderId,
    required this.isMe, // Optional if we calculate it
    required this.time,
    this.type = MessageType.text,
    this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'senderId': senderId,
      'type': type == MessageType.deal ? 'deal' : 'text',
      'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : FieldValue.serverTimestamp(),
    };
  }

  factory ChatMessage.fromMap(Map<String, dynamic> map, String id) {
    // Note: isMe must be calculated where auth user is known
    // For now we set it to false, logic in UI handles it if we pass currentUserId
    
    final timestampVal = map['timestamp'];
    DateTime? dt;
    if (timestampVal is Timestamp) {
      dt = timestampVal.toDate();
    }

    // Format time (simple)
    String timeStr = '';
    if (dt != null) {
      timeStr = "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    }

    return ChatMessage(
      id: id,
      text: map['text'] ?? '',
      senderId: map['senderId'] ?? '',
      isMe: false, // UI must override or we check against a global provider
      time: timeStr.isNotEmpty ? timeStr : 'Now',
      type: map['type'] == 'deal' ? MessageType.deal : MessageType.text,
      timestamp: dt,
    );
  }

  // Mock Data needs update or removal
  static List<ChatMessage> get mockMessages => [];
}
