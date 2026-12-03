import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String id;
  final String text;
  final String userId;
  final String userName;
  final String userAvatarUrl;
  final DateTime timestamp;

  final String? parentId;
  final String? replyToUserName;
  final int likes;
  final List<String> likedBy;

  const CommentModel({
    required this.id,
    required this.text,
    required this.userId,
    required this.userName,
    required this.userAvatarUrl,
    required this.timestamp,
    this.parentId,
    this.replyToUserName,
    this.likes = 0,
    this.likedBy = const [],
  });

  bool isLikedBy(String? uid) => uid != null && likedBy.contains(uid);

  factory CommentModel.fromMap(Map<String, dynamic> map, String id) {
    final likedList = List<String>.from(map['likedBy'] ?? []);
    return CommentModel(
      id: id,
      text: map['text'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Unknown',
      userAvatarUrl: map['userAvatarUrl'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      parentId: map['parentId'],
      replyToUserName: map['replyToUserName'],
      likes: (map['likes'] as num?)?.toInt() ?? likedList.length,
      likedBy: likedList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'userId': userId,
      'userName': userName,
      'userAvatarUrl': userAvatarUrl,
      'timestamp': Timestamp.fromDate(timestamp),
      'parentId': parentId,
      'replyToUserName': replyToUserName,
      'likes': likes,
      'likedBy': likedBy,
    };
  }
}
