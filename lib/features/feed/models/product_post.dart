import 'package:cloud_firestore/cloud_firestore.dart';

class ProductPost {
  final String id;
  final String userId;
  final String userName;
  final String userAvatarUrl;
  final DateTime createdAt;
  final String description;
  final double price;
  final List<String> images;
  final String category;
  final String condition;
  final bool isBoosted;
  final bool isVerified;
  final int likes;
  final List<String> likedBy;
  final int comments;
  final String location;
  final String title;
  final bool isSold;

  const ProductPost({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatarUrl,
    required this.createdAt,
    required this.description,
    required this.price,
    required this.images,
    required this.category,
    required this.condition,
    this.isBoosted = false,
    this.isVerified = false,
    this.likes = 0,
    this.likedBy = const [],
    this.comments = 0,
    required this.location,
    required this.title,
    this.isSold = false,
  });

  bool isLikedBy(String? uid) => uid != null && likedBy.contains(uid);

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  String get imageUrl => images.isNotEmpty ? images.first : '';
  String get formattedPrice => '৳${price.toInt()}';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userAvatarUrl': userAvatarUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'description': description,
      'price': price,
      'images': images,
      'category': category,
      'condition': condition,
      'isBoosted': isBoosted,
      'likes': likes,
      'likedBy': likedBy,
      'comments': comments,
      'location': location,
      'title': title,
      'isSold': isSold,
    };
  }

  factory ProductPost.fromMap(Map<String, dynamic> map) {
    return ProductPost(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? 'Unknown',
      userAvatarUrl: map['userAvatarUrl'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      description: map['description'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      images: List<String>.from(map['images'] ?? []),
      category: map['category'] ?? '',
      condition: map['condition'] ?? '',
      isBoosted: map['isBoosted'] ?? false,
      isVerified: map['isVerified'] ?? false,
      likes: map['likes'] ?? 0,
      likedBy: List<String>.from(map['likedBy'] ?? []),
      comments: map['comments'] ?? 0,
      location: map['location'] ?? '',
      title: map['title'] ?? '',
      isSold: map['isSold'] ?? false,
    );
  }

  // Mock Data
  static List<ProductPost> get mockPosts => [
    ProductPost(
      id: '1',
      userId: 'user1',
      userName: 'Farzana Akhtar',
      userAvatarUrl: 'https://i.pravatar.cc/150?u=farzana',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      title: 'Top',
      description: 'Exclusive Jamdani Saree',
      price: 10500,
      images: ['https://images.unsplash.com/photo-1610123598195-26d9d4d5b94f?ixlib=rb-1.2.1&auto=format&fit=crop&w=500&q=60'],
      category: 'Fashion',
      condition: 'new',
      isBoosted: true,
      likes: 24,
      comments: 5,
      location: 'Dhaka',
    ),
  ];
}
